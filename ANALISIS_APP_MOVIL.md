# Análisis de la app móvil

Este documento resume el estado real de la aplicación Flutter y los cambios que se implementaron en esta iteración.

## 1. Stack y arquitectura

- Gestor de estado: Provider con ChangeNotifier.
- Estado global principal: SessionProvider.
- Navegación: control manual por estado en MainNavigator, sin rutas declarativas ni Router 2.0.
- Arquitectura general: UI en screens, acceso a backend en services, negocio y parseo de JSON en models.
- Soporte de deep links: AppLinks para interceptar URLs del tipo tarjetavecino://redeem?token=... y disparar el flujo de canje desde fuera de la app.

Árbol resumido de carpetas relevantes:

- lib/main.dart: bootstrap, shell autenticado, navegación principal y manejo de deep links.
- lib/config/env.dart: centralización de la URL base del backend con API_BASE_URL.
- lib/providers/: SessionProvider y lógica de sesión.
- lib/services/: ApiClient, ApiService y manejo de token JWT.
- lib/models/: modelos de dominio para comercio, beneficio, noticias, notificaciones, historial y usuario.
- lib/screens/: pantallas de portada, validación, inicio, tarjeta, beneficios, favoritos, noticias, historial, notificaciones, cuenta, datos, ayuda, detalle, QR y scan.
- bin/: smoke test manual del cliente API.
- test/: smoke test automatizado contra backend real.

Paquetes clave:

- provider: gestión de sesión y reactividad.
- http: llamadas REST.
- flutter_secure_storage: persistencia segura del JWT.
- qr_flutter: renderizado de QR en pantalla.
- mobile_scanner: lectura de cámara para QR.
- app_links: deep links para canje de beneficios desde URL externa.
- intl: formato de fechas.
- cupertino_icons: iconos base.

Navegación:

- MainNavigator usa un conjunto de estados internos como portada, validacion, beneficios, favoritos, historial, mis_datos, notificaciones, ayuda y shell.
- El shell autenticado se mantiene en una IndexedStack con tabs principales: Inicio, Tarjeta, Noticias y Mi Cuenta.
- Algunas pantallas se abren por MaterialPageRoute: BeneficiosScreen -> MerchantDetailScreen -> BenefitDetailScreen, y también InicioScreen / BenefitDetailScreen -> ScanQrScreen.
- Se incorporaron deep links para abrir directamente un flujo de canje con token pre-cargado en la cámara o en la validación del QR.

## 2. Pantallas

- PortadaScreen: bienvenida inicial con CTAs para continuar o registrar la cuenta.
- ValidacionScreen: formulario de validación con RUT, fecha de nacimiento y teléfono; sin usuarios hardcodeados; valida RUT con módulo 11 antes de llamar al login.
- InicioScreen: dashboard principal con tarjeta del vecino, QR, acciones rápidas y última noticia.
- TarjetaScreen: vista de la tarjeta digital con QR grande y botón para regenerar token QR.
- ScanQrScreen: lectura de QR desde la cámara, validación y estados de éxito, QR inválido, ya canjeado y error.
- NoticiasScreen: listado de noticias con navegación interna a detalle.
- NoticiaDetalleScreen: detalle completo de una noticia.
- BeneficiosScreen: listado de comercios afiliados y beneficios destacados con favoritos y búsqueda.
- MerchantDetailScreen: detalle del comercio, beneficios asociados y CTA para canjear / solicitar beneficio.
- BenefitDetailScreen: detalle del beneficio, generación de QR temporal y acceso a escaneo/canje.
- FavoritosScreen: listado de beneficios guardados y eliminación de favoritos.
- HistorialScreen: pantalla con consulta real a endpoints de historial si existen; si el backend no los expone, muestra un mensaje claro de gap.
- NotificacionesScreen: listado de notificaciones con marcado individual y masivo como leídas.
- MisDatosScreen: edición de teléfono, email y dirección del perfil.
- CuentaScreen: menú de cuenta con acceso a datos, favoritos, historial, notificaciones, ayuda y logout.
- _AyudaScreen: FAQ interna embebida en MainNavigator.

## 3. Consumo de API

Resumen del acceso al backend:

| Método | Endpoint | Desde dónde | Qué envía | Qué recibe y cómo se usa | Errores / carga |
| --- | --- | --- | --- | --- | --- |
| POST | /login | ApiClient.login, llamado desde SessionProvider.login y ValidacionScreen | rut, birthdate, phone y vecino_id opcional | Devuelve token JWT y datos de usuario; se guarda en secure storage y se hidrata la sesión | Si no responde 200, ApiException; si falta token, error 500; se maneja loading y errores en sesión |
| GET | /me | ApiService.fetchCurrentSessionUser | Token Bearer | Usuario actual | Si da 401 se propaga y reinicia sesión |
| GET | /session | ApiService.fetchCurrentSessionUser | Token Bearer | Alternativa para usuario actual, soporta neighbor, user o data | Si falla, pasa al fallback |
| GET | /card | ApiService.fetchCurrentSessionUser como fallback, ApiService.fetchCard, InicioScreen y TarjetaScreen | Token Bearer | Tarjeta del vecino, nombre, vecino_id, estado y qrToken | Si falla muestra error o fallback parcial |
| POST | /card/regenerate | ApiService.regenerateCardQr, desde TarjetaScreen | Token Bearer | Nueva tarjeta con QR regenerado | Spinner en botón y error visible si falla |
| POST | /benefits/redeem | ApiService.redeemBenefitQr, desde ScanQrScreen | qr_token | Valida y procesa el canje de un beneficio | Maneja éxito, QR inválido (404), ya canjeado (409), y errores generales |
| GET | /benefits | ApiService.fetchBenefits y fetchMerchants | Token Bearer | Lista de beneficios y comercio/beneficios agrupados | Loading/error manejado en la capa service y en UI |
| GET | /merchants | ApiService.fetchMerchants, desde BeneficiosScreen | Token Bearer | Lista de comercios con beneficios anidados | Maneja error, mapeo y recarga |
| GET | /favorites | ApiService.fetchFavorites, desde BeneficiosScreen y FavoritosScreen | Token Bearer | Listado de beneficios favoritos | UI con reintento y snackbars |
| POST | /favorites/{benefitId} | ApiService.addFavorite | Token Bearer | Agrega favorito | Optimistic UI con reversión en error |
| DELETE | /favorites/{benefitId} | ApiService.removeFavorite | Token Bearer | Elimina favorito | Optimistic UI con mensaje de error |
| GET | /notifications | ApiService.fetchNotifications, desde NotificacionesScreen y MainNavigator | Token Bearer | Lista de notificaciones | Badge de no leídas y manejo de carga |
| POST | /notifications/{notificationId}/read | ApiService.markNotificationRead | Token Bearer | Marca una notificación leída | UI optimista con reversión si falla |
| POST | /notifications/read-all | ApiService.markAllNotificationsRead | Token Bearer | Marca todas como leídas | Optimistic UI y recarga si falla |
| GET | /news | ApiService.fetchNews y fetchLatestNews | Token Bearer | Noticias del backend con fallback local | Manejo de 404 y fallback a noticias locales |
| GET | /benefits/history, /benefits/redemptions, /redemptions | ApiService.fetchRedemptionHistory, desde HistorialScreen | Token Bearer | Historial de canjes si backend lo expone | Si todos los endpoints responden 404, se muestra el gap explícito |
| PATCH | /me | ApiService.updateProfile, desde MisDatosScreen | phone, email y address | Perfil actualizado | Spinner, snackbar y fallback para 404 |

Otras llamadas no-HTTP:

- readSavedToken y logout operan sobre storage local.
- fetchUnreadNotificationsCount calcula el total desde /notifications.
- fetchLatestNews deriva de /news con fallback a NewsItem.fallbackLatest.

Patrones de manejo de datos:

- ApiService normaliza listas aceptando data, items, merchants, benefits, favorites, notifications, redemptions, result y variantes del backend.
- ApiClient agrega Authorization: Bearer {token} cuando el request lo requiere y hay un token almacenado.
- ApiClient convierte errores de red a statusCode 0 con mensaje Sin conexión con el servidor.
- Se añade soporte de deep links y extracción del token desde tarjetavecino://redeem?token=... para canje directo.

## 4. Autenticación

- La aplicación no usa login con contraseña ni OAuth; el flujo actual sigue siendo validación por datos personales y luego login contra backend.
- SessionProvider restaura la sesión al arrancar leyendo el token guardado en flutter_secure_storage.
- Si hay token, intenta recuperar el usuario con /me o /session; si ambos fallan, usa /card como fallback parcial.
- Si el backend responde 401, ApiClient limpia el token y SessionProvider elimina la sesión del usuario.
- El JWT se guarda con la clave mph.jwt.token.
- El usuario puede cerrar sesión desde CuentaScreen; eso limpia el token local.
- ValidacionScreen ya no depende de usuarios de prueba hardcodeados; valida RUT con algoritmo módulo 11 antes de enviar al backend.
- El formulario de validación incluye fecha de nacimiento y teléfono; el teléfono se envía dentro del login real y el usuario puede continuar si la respuesta del backend valida la sesión.
- El deep link de redención conserva el token pendiente hasta que la sesión del vecino esté lista y luego abre ScanQrScreen automáticamente.

## 5. Flujo de escaneo de QR

Estado real del código: el flujo de escaneo de QR ya está implementado.

Lo que existe hoy:

- InicioScreen y BenefitDetailScreen muestran acceso visible para escanear y canjear.
- ScanQrScreen usa mobile_scanner para abrir la cámara y leer códigos QR.
- El flujo acepta tanto un QR escaneado desde cámara como un deep link tarjetavecino://redeem?token=....
- Se envía el token a POST /benefits/redeem con body {'qr_token': qrToken}.
- El proceso maneja los estados visuales de:
  - scanning
  - success
  - invalidQr
  - alreadyRedeemed
  - error
- Si el backend responde 404, se presenta el estado de QR inválido.
- Si responde 409, se presenta el estado de ya canjeado.
- Si el backend responde con datos del beneficio canjeado, se muestran nombre del comercio y beneficio, y se confirma la operación.

Lo que falta o sigue siendo gap funcional:

- La app no valida el QR contra un backend externo que exponga una política de redención más compleja más allá del endpoint /benefits/redeem.
- El historial de canjes depende del backend y puede seguir sin existir en alguna instancia del sistema.
- Algunas acciones secundarias de comercio (mapa, llamada, compartir) siguen sin integración real y aparecen deshabilitadas o como placeholder.

Conclusión funcional: la app ya genera QR y además valida QR escaneado contra backend desde el móvil; la parte restante depende de la disponibilidad real del endpoint y del contrato del backend.

## 6. Modelos de datos

- Benefit:
  - Campos: id, merchantId, merchantName, title, category, description, discount, status, fechaFin, icon, color.
  - Parseo flexible con alias como benefit_id, uuid, merchant_id, titulo, nombre, categoria, descripcion, descuento, estado, expiration_date y otros.
- Merchant:
  - Campos: id, name, category, address, schedule, phone, emailContact, imageUrl, logoUrl, rating, reviewCount, benefits.
  - Permite beneficios anidados en keys como benefits, offers, promotions, items o data.
  - Si un beneficio anidado no trae merchant_id o merchant_name, el parser los completa con el comercio padre.
- NewsItem:
  - Campos: id, title, body, imagePath, summary, publishedAt.
  - Normaliza rutas de assets/ y /images/ a assets/images/.
  - Tiene fallbackLatest y fallbackItems integrados.
- NotificationItem:
  - Campos: id, title, body, read, createdAt.
  - Convierte read desde bool, num o string tipo 1, true o yes.
- SessionUser:
  - Campos: id, rut, firstName, lastName, fullName, birthdate, phone, email, address, comuna, vecinoId, status, validUntil.
  - Soporta fullName o nombre_completo, y separa nombre/apellido como fallback.
- RedemptionHistoryItem:
  - Campos: id, merchantName, benefitTitle, status y redeemedAt.
  - Normaliza fechas y QR asociado cuando el backend entrega payload de historial.
- CardViewData:
  - Modelo local de TarjetaScreen, no vive en lib/models.
  - Lee nombre_completo/fullName, vecino_id/vecinoId, estado_tarjeta/status y qrToken/qr_token/token.

## 7. Configuración

- Base URL por defecto: http://127.0.0.1:4000/api/mobile, definida en lib/config/env.dart mediante AppEnv.apiBaseUrl.
- Se centralizó la configuración para que la app consuma la misma URL base en todas las llamadas y no dependa de hardcode en varios puntos.
- La variable API_BASE_URL admite override por compilación o entorno.
- Se agregó deep link con scheme tarjetavecino y host redeem para abrir la app desde enlaces externos.
- En Android se agregaron permisos INTERNET y CAMERA y un intent-filter scheme/host, listo para QR y deep linking.
- En iOS se generó la carpeta ios/ con soporte para la app y se agregó NSCameraUsageDescription para permitir acceso a cámara.
- En pubspec.yaml se incorporó mobile_scanner ^6.0.2.
- El proyecto ya no depende de usuarios de prueba hardcodeados para iniciar sesión.

## 8. Observaciones y gaps

- La app está en estado funcional para flujo principal de validación, sesión, consulta de tarjeta y canje QR desde cámara.
- El flujo de historial de canjes queda condicionado a la existencia de endpoints reales en el backend; el cliente ya maneja el caso de gap con una UI explícita.
- MerchantDetailScreen sigue mostrando datos estáticos y acciones no integradas para mapa, llamada y compartir; se previene el engaño con textos y estado deshabilitado.
- BeneficiosScreen, InicioScreen, TarjetaScreen y ScanQrScreen mantienen una arquitectura orientada a datos reales y manejo de errores visible.
- La navegación sigue siendo manual y no declarativa; no hay routing nombrado ni Navigator 2.0, pero la app cumple con el patrón actual del proyecto.
- La validación del backend sigue siendo crítica: la app intenta procesar QR, historial, notificaciones y beneficiarios según el contrato real del sistema.

Resumen ejecutivo:

- La app ya no solo genera QR: también lo escanea, lo valida y procesa el canje con backend.
- La validación de identidad ya es real y no depende de datos ficticios.
- El mayor gap actual sigue siendo contractual con el backend: historial, redención y algunos datos del dominio deben alinearse con la API real para cerrar completamente el ciclo de negocio.

## Cambios aplicados en esta iteración

- Se centralizó la URL base del backend en lib/config/env.dart con `API_BASE_URL` y fallback por defecto a `http://127.0.0.1:4000/api/mobile`.
- Se eliminó el hardcode del login en ApiClient y se dejó la base URL de forma unificada.
- Se agregó `mobile_scanner` y se creó `ScanQrScreen` para leer QR desde cámara, aceptar token por deep link y enviar `qr_token` a `POST /benefits/redeem`.
- Se implementó manejo visual de éxito, QR inválido, ya canjeado y error general.
- Se añadieron permisos de INTERNET y CAMERA en Android y se configuró el intent-filter scheme tarjetavecino para deep links.
- Se generó la carpeta ios/ con soporte necesario y se incorporó `NSCameraUsageDescription` en Info.plist.
- Se agregaron deep links en MainNavigator para abrir el flujo de canje cuando llega un token externo.
- `InicioScreen` y `BenefitDetailScreen` ahora exponen acceso visible a escanear y canjear beneficios.
- `MerchantDetailScreen` dejó explícito qué acciones siguen pendientes mediante estado deshabilitado y texto visible.
- `HistorialScreen` dejó de ser un placeholder silencioso y ahora consulta endpoints de historial; si el backend no los expone, muestra un mensaje claro de gap.
- `ValidacionScreen` dejó de depender de usuarios de prueba hardcodeados y ahora valida RUT con módulo 11 antes de delegar al backend.
- Se agregó `RedemptionHistoryItem` y la lógica de consulta de `/benefits/history`, `/benefits/redemptions` y `/redemptions` en ApiService.
- Se reforzó la lógica de `ApiService` con soporte extra para endpoints de historial y flujo de canje QR, manteniendo fallback y manejo de errores.