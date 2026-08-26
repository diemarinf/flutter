import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/api_service.dart';

class SessionProvider with ChangeNotifier {
  late final ApiClient _apiClient = ApiClient(
    onUnauthorized: () async {
      _user = null;
      _error = 'Sesion expirada. Inicia sesion nuevamente.';
      notifyListeners();
    },
  );

  late final ApiService _apiService = ApiService(apiClient: _apiClient);
  SessionUser? _user;
  bool _loading = false;
  bool _restoringSession = true;
  String? _error;

  SessionUser? get user => _user;
  bool get loading => _loading;
  bool get restoringSession => _restoringSession;
  String? get error => _error;

  SessionProvider() {
    restoreSession();
  }

  Future<bool> hasSavedToken() async {
    final token = await _apiService.readSavedToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> login({
    required String rut,
    String? birthdate,
    String? password,
    String? phone,
    String? vecinoId,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _apiService.login(
        rut,
        birthdate ?? '',
        password: password,
        phone: phone,
        vecinoId: vecinoId,
      );

      final rawUser = data['neighbor'] ?? data['user'];
      if (rawUser is Map<String, dynamic>) {
        _user = SessionUser.fromJson(rawUser);
      } else if (rawUser is Map) {
        _user = SessionUser.fromJson(Map<String, dynamic>.from(rawUser));
      } else {
        throw Exception('Respuesta de login sin datos de usuario');
      }
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> restoreSession() async {
    _restoringSession = true;
    _error = null;
    notifyListeners();

    try {
      final hasToken = await hasSavedToken();
      if (!hasToken) {
        _user = null;
        return;
      }

      final rawUser = await _apiService.fetchCurrentSessionUser();
      _user = SessionUser.fromJson(rawUser);
    } on ApiUnauthorizedException {
      await _apiService.logout();
      _user = null;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _user = null;
    } finally {
      _restoringSession = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _apiService.logout();
    _user = null;
    notifyListeners();
  }

  void updateLocalProfile({
    required String phone,
    required String email,
    required String address,
  }) {
    final current = _user;
    if (current == null) return;

    _user = SessionUser(
      id: current.id,
      rut: current.rut,
      firstName: current.firstName,
      lastName: current.lastName,
      fullName: current.fullName,
      birthdate: current.birthdate,
      phone: phone,
      email: email,
      address: address,
      comuna: current.comuna,
      vecinoId: current.vecinoId,
      status: current.status,
      validUntil: current.validUntil,
    );
    notifyListeners();
  }
}
