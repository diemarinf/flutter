# Auditoría de integración Flutter ↔ backend mobile

Fecha de auditoría: 2026-08-19
Entidad auditada: app Flutter + backend Express en puerto 4000
Objetivo: comparar el contrato real usado por Flutter con la API de /api/mobile/* que está corriendo en el backend.

## 1) Verificación real del backend

Se verificó en ejecución que el servidor responde en http://127.0.0.1:4000 y que la base de datos real tiene vecinos válidos. La prueba real exitosa fue:

- RUT de prueba real: 12.345.678-5
- fecha_nacimiento: 1985-05-12
- vecino_id real: PH-2026-45821
- token devuelto por login: JWT válido emitido por el backend

Se probó login real y respuestas crudas reales del backend con el flujo móvil.

---

## 2) Contrato esperado por Flutter vs. contrato real del backend

### Punto 1 — Login por RUT

#### a) Endpoint y body que llama Flutter

Archivo: lib/services/api_client.dart

- Método: POST
- Path: /api/mobile/login
- Body enviado:

```json
{
  "rut": "12.345.678-5",
  "birthdate": "1985-05-12",
  "vecino_id": "PH-2026-45821",
  "phone": "912345678"
}
```

Notas:
- `birthdate`, `vecino_id` y `phone` solo se envían si el cliente los tiene cargados.
- En el runtime actual, `ApiClient.login` arma `payload` con `rut`, `birthdate`, `vecino_id` y `phone` opcional.
- El backend real acepta `rut` y `birthdate`; también acepta `vecino_id` si viene en el body, pero no lo exige.

#### b) Campos esperados por Flutter en la respuesta

Flutter lee:

- `data['token']` / `data['jwt']` / `data['accessToken']`
- `data['neighbor']` o `data['user']`
- Luego `SessionUser.fromJson` toma:
  - `fullName` o `nombre_completo`
  - `firstName` / `first_name`
  - `lastName` / `last_name`
  - `birthdate` / `fecha_nacimiento`
  - `status` / `estado_tarjeta`
  - `vecinoId` / `vecino_id`

#### c) Respuesta real del backend

Respuesta real del servidor en 200:

```json
{
  "success": true,
  "message": "Login exitoso",
  "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
  "user": {
    "rut": "12.345.678-5"
  },
  "neighbor": {
    "id": 1,
    "rut": "12.345.678-5",
    "nombre_completo": "Vecino de Prueba",
    "fecha_nacimiento": "1985-05-12",
    "estado_tarjeta": "activo",
    "vecino_id": "PH-2026-45821",
    "qr_token": "8090f0ba271950f61b7a31d6b9548cd6bfdc5ebf49d2b7728e7c631cb233cfd6"
  }
}
```

#### Resultado

- Coincide con lo que Flutter espera en principio.
- El nombre real del backend es `nombre_completo`, `fecha_nacimiento`, `estado_tarjeta`, `vecino_id`, `qr_token`, y Flutter lo soporta con alias en `SessionUser.fromJson`.
- Hay un match real y funcional.

---

### Punto 2 — Consulta de tarjeta / QR del vecino

#### a) Endpoint y body que llama Flutter

- Método: GET
- Path: /api/mobile/card
- Headers: Authorization: Bearer <token>
- Body: ninguno

#### b) Campos esperados por Flutter

Flutter lee:

- `json['qrToken']` o `json['qr_token']` o `json['token']`
- `json['vecino_id']` o `json['vecinoId']`
- `json['nombre_completo']` o `json['fullName']`
- `json['estado_tarjeta']` o `json['status']`

Esto está en:
- lib/screens/tarjeta_screen.dart
- lib/screens/inicio_screen.dart
- lib/services/api_service.dart

#### c) Respuesta real del backend

Respuesta real del backend en 200:

```json
{
  "qrToken": "8090f0ba271950f61b7a31d6b9548cd6bfdc5ebf49d2b7728e7c631cb233cfd6",
  "vecino_id": "PH-2026-45821",
  "nombre_completo": "Vecino de Prueba",
  "estado_tarjeta": "activo"
}
```

#### Resultado

- Coincide con el contrato que Flutter espera.
- El backend devuelve `qrToken` exactamente en el nombre que Flutter lee primero.

---

### Punto 3 — Regeneración de QR

#### a) Endpoint y body que llama Flutter

- Método: POST
- Path: /api/mobile/card/regenerate
- Headers: Authorization: Bearer <token>
- Body: ninguno

#### b) Campos esperados por Flutter

Flutter espera el mismo shape que /card:

- `qrToken`
- `vecino_id`
- `nombre_completo`
- `estado_tarjeta`

#### c) Respuesta real del backend

Respuesta real del backend:

```json
{
  "qrToken": "38c2aad5c5288eb13db432488822f2e167985f74861267cc25e17d258a190ee6",
  "vecino_id": "PH-2026-45821",
  "nombre_completo": "Vecino de Prueba",
  "estado_tarjeta": "activo"
}
```

#### Resultado

- Coincide.
- El backend rota el QR y devuelve el nuevo token bajo el mismo nombre esperado por Flutter.

---

### Punto 4 — Escaneo y redención

#### a) Endpoint y body que llama Flutter

Archivo: lib/services/api_service.dart

- Método: POST
- Path: /api/mobile/benefits/redeem
- Body:

```json
{
  "qr_token": "<token-escaneado>"
}
```

Importante:
- Flutter no manda `neighbor_id` en el body.
- La identificación del vecino proviene del JWT en Authorization Bearer.

#### b) Campos esperados por Flutter en la respuesta

Flutter en `ScanQrScreen.redeemToken()` hace:

- `decoded = await _apiService.redeemBenefitQr(qrToken)`
- luego extrae un `Map` y busca campos:
  - `merchant_name` / `merchantName` / `merchant`
  - `benefit_title` / `benefitTitle` / `benefit_name` / `title`

Luego arma el estado visual de éxito.

También maneja errores específicos según `statusCode`:

- 404 -> QR inválido
- 409 -> ya canjeado
- otro -> error general

#### c) Respuesta real del backend

Caso exitoso:

```json
{
  "merchantName": "Pizzerias dieguini",
  "benefitTitle": "Pizza gratis",
  "redeemedAt": "2026-08-19T19:55:57.419Z"
}
```

Caso ya canjeado:

```json
{
  "error": "Beneficio ya canjeado"
}
```

Caso QR inválido o inactivo:

```json
{
  "error": "Beneficio no encontrado o no activo"
}
```

#### Resultado

- El contrato de request coincide con lo que Flutter envía: `qr_token`.
- El backend valida el vecino vía JWT y no necesita `neighbor_id` en el body.
- El error de reuso es 409 con texto `Beneficio ya canjeado`. Flutter lo distingue de un fallo genérico y lo mapea a `alreadyRedeemed`, no como error genérico.
- Eso está bien alineado con el comportamiento esperado en UI.

---

### Punto 5 — Manejo de 401 / sesión expirada

#### a) Qué hace backend

Ruta protegida con middleware `requireMobileAuth`:

- Si no hay Authorization Bearer -> 401
- Si el JWT no valida -> 401
- Respuesta:

```json
{
  "error": "Token invalido o expirado"
}
```

#### b) Qué hace Flutter

En `ApiClient.request()`:

- si response.statusCode == 401:
  - llama `_handleUnauthorized()`
  - limpia token
  - ejecuta `onUnauthorized`

En `SessionProvider`:

```dart
late final ApiClient _apiClient = ApiClient(
  onUnauthorized: () async {
    _user = null;
    _error = 'Sesion expirada. Inicia sesion nuevamente.';
    notifyListeners();
  },
);
```

Y en `restoreSession()`:

- si `ApiUnauthorizedException`, limpia token y pone `_user = null`.

#### Resultado

- El mobile está alineado con el comportamiento de logout/redirect del portal web.
- No queda UI mostrando sesión viva con datos viejos.
- Coincide con la política de invalidación de sesión.

---

### Punto 6 — Fechas y manejo de timezone

#### a) Qué devuelve el backend

- Login /me: `fecha_nacimiento` llega como fecha pura: `1985-05-12`
- Redención: `redeemedAt` llega como ISO UTC con Z: `2026-08-19T19:55:57.419Z`
- La tarjeta no devuelve fechas de vigencia en la respuesta de /card ni /card/regenerate

#### b) Qué espera Flutter

- `SessionUser.fromJson` almacena `birthdate` como string sin parseo.
- `HistorialScreen` hace:

```dart
DateTime.parse(raw).toLocal()
```

y luego formatea con `DateFormat('dd/MM/yyyy HH:mm')`.

Esto es compatible con ISO UTC con Z.

#### c) Comportamiento en Chile

- `toLocal()` convierte la fecha UTC al huso horario local.
- En Chile esto produce el ajuste correcto.
- Para `fecha_nacimiento`, se usa string pura y sin parseo; ahí no hay riesgo de timezone.

#### Resultado

- Hay compatibilidad real y coherente con el backend.
- El único punto a tener en cuenta es que `fecha_nacimiento` no debería ser un timestamp, sino una fecha ISO tipo YYYY-MM-DD; eso es exactamente lo que el backend devuelve.

---

## 3) Matriz final de coincidencia

| Punto | Flutter espera | Backend real | Estado |
| --- | --- | --- | --- |
| Login por RUT | POST /api/mobile/login con rut + birthdate + opcionales | POST /api/mobile/login, acepta rut + birthdate + vecino_id + phone | Coincide |
| Token JWT | token o jwt | token | Coincide |
| Datos del vecino | neighbor o user con nombre_completo, fecha_nacimiento, estado_tarjeta, vecino_id | neighbor con esos campos | Coincide |
| Tarjeta/QR | /api/mobile/card -> qrToken, vecino_id, nombre_completo, estado_tarjeta | mismo payload | Coincide |
| Regeneración QR | /api/mobile/card/regenerate -> mismo payload | mismo payload | Coincide |
| Canje QR | POST /api/mobile/benefits/redeem con qr_token | acepta qr_token y valida por JWT | Coincide |
| Error ya canjeado | 409 -> UI específica | 409 { error: "Beneficio ya canjeado" } | Coincide |
| Error invalido | 404 -> QR inválido | 404 { error: "Beneficio no encontrado o no activo" } | Coincide |
| 401 de sesión | limpiar token y redirigir al login | 401 { error: "Token invalido o expirado" } | Coincide |
| Fechas | ISO y DD/MM | fecha_nacimiento como YYYY-MM-DD; redeemedAt ISO UTC | Coincide |

## 4) Desajustes reales detectados

Los desajustes reales no son de backend/mobile core, sino de integración conceptual del proyecto y de endpoints extra que el cliente app podría intentar consumir en la pantalla de historial:

1. El historial de canjes del móvil no está implementado en /api/mobile como endpoint real en esta versión del backend.
   - Flutter intenta llamar a /benefits/history, /benefits/redemptions y /redemptions en `ApiService.fetchRedemptionHistory()`.
   - El backend actual en /api/mobile no expone esos paths.
   - Resultado: `HistorialScreen` detecta un 404 claro y muestra un gap explícito, no un fallo silencioso.

2. El backend tiene un alias de login extra: /api/auth/login (en app.js), pero el app Flutter usa /api/mobile/login, que es el flujo correcto y consistente para móvil.

3. El flujo de “portal comercio” usa `merchant_credentials` y `neighbors` en otras rutas, pero no reemplaza el contrato móvil. La fuente real de credenciales del vecino está en la tabla `neighbors`, no en `.env` para la app móvil.

Estos puntos no invalidan la integración principal del móvil; solo marcan la necesidad de ajustar algunos endpoints o contratos extra para historial/reportes.

## 5) Conclusión

La integración mobile real está mayormente coherente y funcional:

- login por RUT
- almacenamiento del JWT
- recuperación de estátus y tarjeta
- regeneración de QR
- escaneo y redención de beneficio por QR
- invalidación de sesión en 401

El punto principal que sigue siendo un gap de negocio no es la base técnica del app móvil, sino que el historial de redenciones y otros endpoints extra no están expuestos por el backend actual bajo /api/mobile/*, así que el cliente maneja ese caso con UI de gap y 404 explícito.

---

## 6) Recomendación para la FASE 2

La FASE 2 solo debe corregir lo estrictamente necesario si hay desajuste de shape o status code, y no reescribir flujos bien integrados. En este caso, la integración central del móvil está funcionando; el trabajo de corrección, si aparece, sería puntual y se centrará en:

- endpoint(s) extra de historial si se quiere exponer en mobile
- alineación de errores de negocio si el backend cambia textos o status codes
- endurecimiento de parseo de payloads si se alteran nombres de campos en futuras versiones

No se ve una necesidad de reescribir la arquitectura HTTP de Flutter ni de introducir Dio.
