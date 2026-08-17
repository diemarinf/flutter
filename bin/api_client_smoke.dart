import 'package:http/http.dart' as http;
import 'package:mph_app/config/env.dart';
import 'package:mph_app/services/api_client.dart';
import 'package:mph_app/services/token_storage.dart';



Future<void> main() async {
  final storage = MemoryTokenStorage();

  final client = ApiClient(
    httpClient: http.Client(),
    tokenStorage: storage,
      baseUrl: AppEnv.apiBaseUrl,
    onUnauthorized: () async {
      // ignore: avoid_print
      print('onUnauthorized() ejecutado: token limpiado');
    },
  );

  const rut = '12.345.678-5';
  const birthdate = '1985-05-12';

  // ignore: avoid_print
  print('1) Login -> POST /login');
  final login = await client.login(rut: rut, birthdate: birthdate);
  final token = await client.readSavedToken();
  // ignore: avoid_print
  print('   Login OK. Token guardado: ${token != null && token.isNotEmpty}');
  // ignore: avoid_print
  print('   Usuario recibido: ${login['user'] is Map ? login['user']['fullName'] ?? login['user']['name'] ?? '-' : '-'}');

  // ignore: avoid_print
  print('2) Request protegida -> GET /benefits');
  final benefitsResponse = await client.get('/benefits');
  final count = benefitsResponse is List
      ? benefitsResponse.length
      : (benefitsResponse is Map && benefitsResponse['benefits'] is List)
          ? (benefitsResponse['benefits'] as List).length
          : 0;
  // ignore: avoid_print
  print('   Beneficios recibidos: $count');

  await client.logout();
  // ignore: avoid_print
  print('3) Logout local -> token limpiado: ${(await client.readSavedToken()) == null}');
}
