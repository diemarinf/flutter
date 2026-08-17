import '../models/benefit.dart';
import '../models/merchant.dart';
import '../models/news_item.dart';
import '../models/notification_item.dart';
import '../models/redemption_history_item.dart';
import 'api_client.dart';

class ApiService {
  ApiService({ApiClient? apiClient}) : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  bool _isLoadingBenefits = false;
  String? _benefitsError;

  bool get isLoadingBenefits => _isLoadingBenefits;
  String? get benefitsError => _benefitsError;

  Future<Map<String, dynamic>> login(
    String rut,
    String birthdate, {
    String? vecinoId,
    String? phone,
  }) async {
    return _apiClient.login(
      rut: rut,
      birthdate: birthdate,
      vecinoId: vecinoId,
      phone: phone,
    );
  }

  Future<void> logout() => _apiClient.logout();
  Future<String?> readSavedToken() => _apiClient.readSavedToken();

  Future<Map<String, dynamic>> fetchCurrentSessionUser() async {
    final candidates = <String>['/me', '/session'];

    for (final path in candidates) {
      try {
        final decoded = await _apiClient.get(path);
        if (decoded is! Map<String, dynamic>) continue;

        final rawUser =
            decoded['neighbor'] ?? decoded['user'] ?? decoded['data'];
        if (rawUser is Map<String, dynamic>) return rawUser;
        if (rawUser is Map) return Map<String, dynamic>.from(rawUser);
      } on ApiUnauthorizedException {
        rethrow;
      } catch (_) {
        // Try the next endpoint.
      }
    }

    // Fallback para backends que no exponen /me o /session, pero si /card.
    final cardDecoded = await _apiClient.get('/card');
    if (cardDecoded is Map<String, dynamic>) {
      return {
        'fullName':
            cardDecoded['nombre_completo'] ?? cardDecoded['fullName'] ?? '',
        'vecinoId': cardDecoded['vecino_id'] ?? cardDecoded['vecinoId'] ?? '',
        'status':
            cardDecoded['estado_tarjeta'] ?? cardDecoded['status'] ?? 'activo',
      };
    }
    if (cardDecoded is Map) {
      final card = Map<String, dynamic>.from(cardDecoded);
      return {
        'fullName': card['nombre_completo'] ?? card['fullName'] ?? '',
        'vecinoId': card['vecino_id'] ?? card['vecinoId'] ?? '',
        'status': card['estado_tarjeta'] ?? card['status'] ?? 'activo',
      };
    }

    throw Exception('No se pudo recuperar la sesion actual');
  }

  Future<Map<String, dynamic>> fetchCard() async {
    final decoded = await _apiClient.get('/card');
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw Exception('Respuesta invalida al consultar tarjeta');
  }

  Future<Map<String, dynamic>> regenerateCardQr() async {
    final decoded = await _apiClient.post('/card/regenerate');
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw Exception('Respuesta invalida al regenerar QR');
  }

  Future<Map<String, dynamic>> redeemBenefitQr(String qrToken) async {
    final decoded = await _apiClient.post(
      '/benefits/redeem',
      body: {'qr_token': qrToken},
    );

    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    throw Exception('Respuesta invalida al canjear beneficio');
  }

  List<dynamic> _extractListPayload(dynamic decoded) {
    if (decoded is List) return decoded;

    if (decoded is Map<String, dynamic>) {
      final candidates = [
        decoded['data'],
        decoded['items'],
        decoded['merchants'],
        decoded['benefits'],
        decoded['favorites'],
        decoded['notifications'],
        if (decoded['result'] is Map<String, dynamic>) ...[
          (decoded['result'] as Map<String, dynamic>)['data'],
          (decoded['result'] as Map<String, dynamic>)['items'],
          (decoded['result'] as Map<String, dynamic>)['merchants'],
          (decoded['result'] as Map<String, dynamic>)['benefits'],
          (decoded['result'] as Map<String, dynamic>)['favorites'],
          (decoded['result'] as Map<String, dynamic>)['notifications'],
        ],
      ];

      for (final candidate in candidates) {
        if (candidate is List) return candidate;
      }

      // Algunos endpoints retornan un único objeto en vez de lista.
      return [decoded];
    }

    return const [];
  }

  Future<List<Benefit>> fetchBenefits() async {
    _isLoadingBenefits = true;
    _benefitsError = null;

    try {
      final decoded = await _apiClient.get('/benefits');
      final data = _extractListPayload(decoded);

      if (data.isEmpty) {
        return <Benefit>[];
      }

      return data
          .whereType<Map>()
          .map((json) => Benefit.fromJson(Map<String, dynamic>.from(json)))
          .toList();
    } on ApiException catch (e) {
      _benefitsError = 'Error al cargar beneficios (${e.statusCode})';
      throw Exception(_benefitsError);
    } finally {
      _isLoadingBenefits = false;
    }
  }

  Future<List<Merchant>> fetchMerchants() async {
    _isLoadingBenefits = true;
    _benefitsError = null;

    try {
      // ignore: avoid_print
      print('GET ${_apiClient.baseUrl}/merchants');
      final decoded = await _apiClient.get('/merchants');
      final data = _extractListPayload(decoded);

      final benefitsDecoded = await _apiClient.get('/benefits');
      final benefitsData = _extractListPayload(benefitsDecoded);
      final benefitsByMerchant = <String, List<Benefit>>{};

      for (final item in benefitsData.whereType<Map>()) {
        final benefit = Benefit.fromJson(Map<String, dynamic>.from(item));
        final merchantId = benefit.merchantId.trim();
        if (merchantId.isEmpty) continue;
        benefitsByMerchant.putIfAbsent(merchantId, () => <Benefit>[]).add(benefit);
      }

      if (data.isEmpty) {
        return <Merchant>[];
      }

      final merchants = <Merchant>[];
      for (final item in data.whereType<Map>()) {
        try {
          final parsed = Merchant.fromJson(Map<String, dynamic>.from(item));
          final mergedBenefits = parsed.benefits.isNotEmpty
              ? parsed.benefits
              : (benefitsByMerchant[parsed.id.trim()] ?? const <Benefit>[]);

          merchants.add(
            Merchant(
              id: parsed.id,
              name: parsed.name,
              category: parsed.category,
              address: parsed.address,
              schedule: parsed.schedule,
              phone: parsed.phone,
              emailContact: parsed.emailContact,
              imageUrl: parsed.imageUrl,
              logoUrl: parsed.logoUrl,
              rating: parsed.rating,
              reviewCount: parsed.reviewCount,
              latitude: parsed.latitude,
              longitude: parsed.longitude,
              benefits: mergedBenefits,
            ),
          );
        } catch (e) {
          // ignore: avoid_print
          print('Error al mapear la lista: $e');
        }
      }
      return merchants;
    } on ApiException catch (e) {
      // ignore: avoid_print
      print('Error al cargar comercios: $e');
      // ignore: avoid_print
      print('Status code: ${e.statusCode}');
      _benefitsError = 'Error al cargar comercios (${e.statusCode})';
      throw Exception(_benefitsError);
    } catch (e) {
      // ignore: avoid_print
      print('Error al cargar comercios: $e');
      _benefitsError = 'Error al cargar comercios';
      throw Exception(_benefitsError);
    } finally {
      _isLoadingBenefits = false;
    }
  }

  Future<List<Benefit>> fetchFavorites() async {
    final decoded = await _apiClient.get('/favorites');
    final data = _extractListPayload(decoded);

    if (data.isEmpty) return <Benefit>[];

    return data
        .whereType<Map>()
        .map((json) => Benefit.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<void> addFavorite(String benefitId) async {
    await _apiClient.post('/favorites/$benefitId');
  }

  Future<void> removeFavorite(String benefitId) async {
    await _apiClient.delete('/favorites/$benefitId');
  }

  Future<List<NotificationItem>> fetchNotifications() async {
    final decoded = await _apiClient.get('/notifications');
    final data = _extractListPayload(decoded);

    if (data.isEmpty) return <NotificationItem>[];

    return data
        .whereType<Map>()
        .map((json) =>
            NotificationItem.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<NotificationItem?> markNotificationRead(String notificationId) async {
    final decoded =
        await _apiClient.post('/notifications/$notificationId/read');
    if (decoded is Map<String, dynamic>) {
      return NotificationItem.fromJson(decoded);
    }
    if (decoded is Map) {
      return NotificationItem.fromJson(Map<String, dynamic>.from(decoded));
    }
    return null;
  }

  Future<void> markAllNotificationsRead() async {
    await _apiClient.post('/notifications/read-all');
  }

  Future<int> fetchUnreadNotificationsCount() async {
    final notifications = await fetchNotifications();
    return notifications.where((n) => !n.read).length;
  }

  Future<List<RedemptionHistoryItem>> fetchRedemptionHistory() async {
    final paths = <String>[
      '/benefits/history',
      '/benefits/redemptions',
      '/redemptions',
    ];
    ApiException? lastNotFound;

    for (final path in paths) {
      try {
        final decoded = await _apiClient.get(path);
        final data = _extractListPayload(decoded);

        if (data.isEmpty) {
          if (decoded is Map<String, dynamic>) {
            return [RedemptionHistoryItem.fromJson(decoded)];
          }
          if (decoded is Map) {
            return [RedemptionHistoryItem.fromJson(
                Map<String, dynamic>.from(decoded))];
          }
          return <RedemptionHistoryItem>[];
        }

        return data
            .whereType<Map>()
            .map((json) => RedemptionHistoryItem.fromJson(
                Map<String, dynamic>.from(json)))
            .toList();
      } on ApiException catch (e) {
        if (e.statusCode == 404) {
          lastNotFound = e;
          continue;
        }
        rethrow;
      }
    }

    throw ApiException(
      statusCode: 404,
      message: lastNotFound?.message ??
          'El backend todavia no expone historial de canjes',
    );
  }

  Future<NewsItem> fetchLatestNews() async {
    final news = await fetchNews();
    return news.isNotEmpty ? news.first : NewsItem.fallbackLatest;
  }

  Future<List<NewsItem>> fetchNews() async {
    try {
      final decoded = await _apiClient.get('/news');
      final data = _extractListPayload(decoded);

      if (data.isNotEmpty) {
        return data
            .whereType<Map>()
            .map((json) => NewsItem.fromJson(Map<String, dynamic>.from(json)))
            .toList();
      }

      if (decoded is Map<String, dynamic>) {
        return [NewsItem.fromJson(decoded)];
      }
      if (decoded is Map) {
        return [NewsItem.fromJson(Map<String, dynamic>.from(decoded))];
      }
    } on ApiException catch (e) {
      if (e.statusCode != 404) {
        rethrow;
      }
    }

    return NewsItem.fallbackItems;
  }

  Future<Map<String, dynamic>> updateProfile({
    required String phone,
    required String email,
    required String address,
  }) async {
    final payload = {
      'phone': phone,
      'email': email,
      'address': address,
    };

    try {
      final decoded = await _apiClient.patch('/me', body: payload);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }

    return {
      'user': payload,
      'fallback': true,
    };
  }
}
