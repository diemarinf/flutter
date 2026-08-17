import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:mph_app/config/env.dart';
import 'package:mph_app/services/api_client.dart';
import 'package:mph_app/services/api_service.dart';
import 'package:mph_app/services/token_storage.dart';

void main() {
  test('ApiClient login + request protegida contra backend real', () async {
    final storage = MemoryTokenStorage();

    final client = ApiClient(
      httpClient: http.Client(),
      tokenStorage: storage,
      baseUrl: AppEnv.apiBaseUrl,
      onUnauthorized: () async {
        // Si ocurre 401 durante este smoke test, se limpiará token.
      },
    );

    final login = await client.login(
      rut: '12.345.678-5',
      vecinoId: 'PH-2026-45821',
    );
    final service = ApiService(apiClient: client);

    final savedToken = await client.readSavedToken();
    expect(savedToken, isNotNull, reason: 'El token debe persistirse tras login');
    expect(savedToken, isNotEmpty);

    final restoredUser = await service.fetchCurrentSessionUser();
    final restoredVecinoId = (restoredUser['vecino_id'] ?? restoredUser['vecinoId'] ?? '').toString();
    expect(restoredVecinoId, isNotEmpty, reason: 'Debe recuperar usuario desde token para auto-login');

    final benefits = await client.get('/benefits');
    // ignore: avoid_print
    print('RAW /benefits response: $benefits');
    expect(
      benefits is List || (benefits is Map && benefits['benefits'] is List),
      isTrue,
      reason: 'La respuesta de /benefits debe ser lista o map con lista',
    );

    final card = await service.fetchCard();
    final qr1 = (card['qrToken'] ?? card['qr_token'] ?? '').toString();
    expect(qr1, isNotEmpty, reason: 'La tarjeta debe devolver qrToken');

    final regenerated = await service.regenerateCardQr();
    final qr2 = (regenerated['qrToken'] ?? regenerated['qr_token'] ?? '').toString();
    expect(qr2, isNotEmpty, reason: 'Regenerate debe devolver qrToken');
    expect(qr2, isNot(equals(qr1)), reason: 'El QR debe cambiar tras regenerar');

    final merchants = await service.fetchMerchants();
    expect(merchants, isNotNull);
    final targetMerchant = merchants.firstWhere(
      (m) => m.id == '2' || m.name.toLowerCase().contains('dieguini'),
      orElse: () => merchants.first,
    );
    expect(targetMerchant.benefits.length, greaterThanOrEqualTo(2));
    // ignore: avoid_print
    print('MERCHANT_BENEFITS_COUNT ${targetMerchant.benefits.length}');
    // ignore: avoid_print
    print(
      'MERCHANT_BENEFIT_TITLES ${targetMerchant.benefits.map((b) => b.title).join(' | ')}',
    );
    // ignore: avoid_print
    print('MERCHANTS_MAPPED_COUNT ${merchants.length}');

    await client.logout();
    expect(await client.readSavedToken(), isNull, reason: 'Logout debe limpiar token');

    // Salida visible en consola para evidencia del smoke test.
    // ignore: avoid_print
    print(
      'SMOKE_OK login+restore+card /benefits user=${login['user'] ?? login['neighbor'] ?? '-'} qrChanged=${qr1 != qr2}',
    );
  });
}
