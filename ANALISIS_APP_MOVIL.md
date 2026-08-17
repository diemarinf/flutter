# Análisis de la app móvil

Este documento resume el código de la app Flutter revisada y el estado real de su implementación.

## 1. Stack y arquitectura

- Gestor de estado: Provider con ChangeNotifier.
- Estado global principal: SessionProvider.
- Navegación: control manual por estado en MainNavigator, sin rutas nombradas ni router declarativo.
- Arquitectura general: UI en screens, acceso a backend en services, parseo de JSON en models.

Árbol resumido de carpetas relevantes:

- lib/main.dart: entrada, shell autenticado y navegación principal.
- lib/providers/: SessionProvider y lógica de sesión.
- lib/services/: ApiClient, ApiService y almacenamiento de token.
- lib/models/: modelos de dominio para comercio, beneficio, noticias, notificaciones y usuario.
- lib/screens/: pantallas de portada, validación, inicio, tarjeta, beneficios, favoritos, noticias, notificaciones, cuenta, datos, ayuda y detalle.
- bin/: smoke test manual del cliente API.
- test/: smoke test automatizado contra backend real.

Paquetes clave:

- provider: gestión de sesión y reactividad.
- http: llamadas REST.
- flutter_secure_storage: persistencia segura del JWT.
- qr_flutter: renderizado de QR en pantalla.
- intl: formato de fechas.
- cupertino_icons: iconos base.
- lucide_icons y shared_preferences: declarados en pubspec, pero no vi uso directo en el código revisado.

Navegación:

- No hay rutas nombradas ni Navigator 2.0.
- MainNavigator usa un estado interno con strings como portada, validacion, beneficios, favoritos, historial, mis_datos, notificaciones, ayuda y shell.
- El shell autenticado usa IndexedStack con cuatro tabs: Inicio, Tarjeta, Noticias y Mi Cuenta.
- Algunos detalles se abren con MaterialPageRoute: BeneficiosScreen abre MerchantDetailScreen, MerchantDetailScreen abre BenefitDetailScreen, NoticiasScreen abre NoticiaDetalleScreen.

## 2. Pantallas

- PortadaScreen: pantalla de bienvenida inicial con CTA para continuar o registrarse.
- ValidacionScreen: formulario de validación/autenticación con datos de prueba y disparo de login.
- InicioScreen: dashboard principal con tarjeta del vecino, QR, acciones rápidas y última noticia.
- TarjetaScreen: vista de la tarjeta digital con QR grande y botón para regenerarlo.
- NoticiasScreen: listado de noticias con navegación interna a detalle.
- NoticiaDetalleScreen: detalle completo de una noticia.
- BeneficiosScreen: listado de comercios afiliados/beneficios destacados, favoritos y búsqueda.
- MerchantDetailScreen: detalle de comercio adherido, lista de beneficios del comercio y CTA para generar QR.
- BenefitDetailScreen: detalle de beneficio con overlay temporal de QR generado por la app.
- FavoritosScreen: listado de beneficios favoritos y eliminación de favorito.
- HistorialScreen: pantalla placeholder sin historial real conectado.
- NotificacionesScreen: listado de notificaciones con marcado individual y masivo como leídas.
- MisDatosScreen: edición de teléfono, email y dirección del perfil.
- CuentaScreen: menú de cuenta con acceso a datos, favoritos, notificaciones, historial, ayuda y logout.
- _AyudaScreen: FAQ interna embebida en main.dart.

## 3. Consumo de API

Resumen del acceso al backend:

| Método | Endpoint | Desde dónde | Qué envía | Qué recibe y cómo se usa | Errores / carga |
| --- | --- | --- | --- | --- | --- |
| POST | /login | ApiClient.login, llamado desde SessionProvider.login y ValidacionScreen | rut, vecino_id, birthdate opcional y phone opcional; el vecino_id se normaliza con un valor por defecto si viene vacío | Debe devolver un objeto JSON con token o jwt y datos de usuario; el token se guarda en secure storage y el usuario se hidrata en SessionProvider | Si no responde 200, ApiException; si no viene token, error 500; se marca loading en SessionProvider y se muestra session.error en ValidacionScreen |
| GET | /me | ApiService.fetchCurrentSessionUser | Token Bearer si existe | Devuelve el usuario de sesión actual y se convierte a SessionUser | Si da 401 se propaga; otros errores prueban el siguiente endpoint |
| GET | /session | ApiService.fetchCurrentSessionUser | Token Bearer si existe | Mismo objetivo que /me; soporta claves neighbor, user o data | Si falla, pasa al fallback |
| GET | /card | ApiService.fetchCurrentSessionUser como fallback, ApiService.fetchCard, InicioScreen y TarjetaScreen | Token Bearer si existe | Devuelve datos de tarjeta: nombre, vecino_id, estado y qrToken/qr_token/token | Si falla, muestra error y/o fallback parcial |
| POST | /card/regenerate | ApiService.regenerateCardQr, desde TarjetaScreen | Token Bearer si existe, sin body | Devuelve tarjeta actualizada con nuevo qrToken | Se muestra spinner en el botón y error visible si falla |
| GET | /benefits | ApiService.fetchBenefits | Token Bearer si existe | Lista de beneficios, convertidos con Benefit.fromJson | Se controla loading/error en ApiService, aunque en UI la pantalla principal usa fetchMerchants |
| GET | /merchants | ApiService.fetchMerchants, desde BeneficiosScreen | Token Bearer si existe | Lista de comercios; cada comercio puede traer beneficios anidados y se mapea a Merchant.fromJson | Maneja error en ApiService, error de mapeo por item y estado de recarga en pantalla |
| GET | /favorites | ApiService.fetchFavorites, desde BeneficiosScreen y FavoritosScreen | Token Bearer si existe | Lista de beneficios favoritos | Reintento y snackbars en UI |
| POST | /favorites/{benefitId} | ApiService.addFavorite, desde BeneficiosScreen | Token Bearer si existe, sin body | Confirma alta de favorito | Optimistic UI; si falla revierte el estado y muestra snackbar |
| DELETE | /favorites/{benefitId} | ApiService.removeFavorite, desde BeneficiosScreen y FavoritosScreen | Token Bearer si existe, sin body | Confirma baja de favorito | Revert optimistic UI y snackbar de error |
| GET | /notifications | ApiService.fetchNotifications, desde NotificacionesScreen y cálculo de badge en MainNavigator | Token Bearer si existe | Lista de notificaciones, convertidas a NotificationItem | Loading, reintento y badge de no leídas |
| POST | /notifications/{notificationId}/read | ApiService.markNotificationRead, desde NotificacionesScreen | Token Bearer si existe, sin body | Devuelve la notificación marcada como leída | UI optimista; si falla revierte el cambio y muestra snackbar |
| POST | /notifications/read-all | ApiService.markAllNotificationsRead, desde NotificacionesScreen | Token Bearer si existe, sin body | Marca todas como leídas | UI optimista; si falla recarga desde backend |
| GET | /news | ApiService.fetchNews, desde InicioScreen y NoticiasScreen | Token Bearer si existe | Lista de noticias; si viene vacía o 404 usa fallback local de NewsItem | Hay fallback local y manejo de 404 específico |
| PATCH | /me | ApiService.updateProfile, desde MisDatosScreen | phone, email y address | Devuelve el perfil actualizado; si responde 404 se retorna un fallback local con user y fallback=true | Spinner de guardado y snackbar de éxito/error |

Otras llamadas no-HTTP:

- readSavedToken y logout operan sobre storage local.
- fetchUnreadNotificationsCount deriva el total desde /notifications.
- fetchLatestNews deriva de /news con fallback a NewsItem.fallbackLatest.

Patrones de manejo de datos:

- ApiService normaliza respuestas de lista aceptando data, items, merchants, benefits, favorites, notifications y variantes dentro de result.
- ApiClient agrega Authorization: Bearer {token} si el request requiere autenticación y hay token guardado.
- ApiClient convierte errores de red a statusCode 0 con mensaje Sin conexion con el servidor.

## 4. Autenticación

- La app no usa login por contraseña ni OAuth; el flujo actual es de validación por datos personales y luego login contra backend.
- SessionProvider intenta restaurar sesión al arrancar leyendo el token guardado en flutter_secure_storage.
- Si hay token, intenta recuperar el usuario con /me o /session; si ambos fallan, usa /card como fallback parcial.
- Si el backend responde 401, ApiClient borra el token y SessionProvider limpia el usuario.
- El JWT se guarda con la clave mph.jwt.token.
- El usuario puede cerrar sesión desde CuentaScreen; eso limpia solo el token local.
- ValidacionScreen limita el acceso a dos usuarios de prueba hardcodeados y usa ese vecindario para llamar a login.
- En la UI de validación se capturan RUT, fecha de nacimiento y teléfono, pero el teléfono no se envía al login actual desde el formulario.

## 5. Flujo de escaneo de QR

Estado real del código: el flujo de escaneo de QR no está implementado.

Lo que sí existe es generación de QR en pantalla:

- InicioScreen muestra el qrToken devuelto por /card con qr_flutter.
- TarjetaScreen vuelve a mostrar el mismo qrToken y permite regenerarlo con /card/regenerate.
- BenefitDetailScreen crea un QR temporal local con benefitId, merchant, issuedAt y nonce, con expiración visual de 15 minutos.
- MerchantDetailScreen abre BenefitDetailScreen al tocar Solicitar beneficio.

Lo que no existe en el código revisado:

- No hay dependencia de cámara o escáner como mobile_scanner, qr_code_scanner o camera.
- No hay permiso de cámara en AndroidManifest.
- No hay Info.plist ni carpeta ios en el workspace para permisos de cámara en iOS.
- No hay pantalla que abra cámara para leer un QR del comercio o del beneficio.
- No hay endpoint específico de validación/canje de QR consumido desde la app.
- No hay manejo visual de éxito, QR inválido o beneficio ya canjeado porque ese flujo no aparece implementado.

Conclusión funcional: la app hoy genera y presenta QR, pero no valida QR escaneado contra el backend desde el móvil.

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
  - Normaliza imágenes de assets/ y /images/ a assets/images/.
  - Tiene fallbackLatest y fallbackItems embebidos en código.
- NotificationItem:
  - Campos: id, title, body, read, createdAt.
  - Convierte read desde bool, num o string tipo 1, true o yes.
- SessionUser:
  - Campos: id, rut, firstName, lastName, fullName, birthdate, phone, email, address, comuna, vecinoId, status, validUntil.
  - Soporta fullName o nombre_completo, y separa nombre/apellido como fallback.
- CardViewData:
  - Modelo local de TarjetaScreen, no vive en lib/models.
  - Lee nombre_completo/fullName, vecino_id/vecinoId, estado_tarjeta/status y qrToken/qr_token/token.

## 7. Configuración

- Base URL por defecto: http://127.0.0.1:4000/api/mobile, definida en ApiClient._defaultBaseUrl.
- Login URL: también está hardcodeada a http://127.0.0.1:4000/api/mobile/login dentro de ApiClient.login.
- En bin/api_client_smoke.dart y test/api_client_smoke_test.dart se sobreescribe la base a http://localhost:4010/api/mobile.
- No encontré un archivo de env o config centralizado para URL de API.

Permisos y plataforma:

- Android main manifest: no declara INTERNET ni CAMERA.
- Android debug manifest: sí declara INTERNET.
- Android profile manifest: sí declara INTERNET.
- No vi manifest de release en el workspace, así que el permiso real de red para release queda como punto a revisar.
- No hay permisos de cámara en AndroidManifest.
- No existe carpeta ios ni Info.plist en el workspace, así que no hay permiso de cámara para iOS definido aquí.
- web/manifest.json y web/index.html usan configuración PWA por defecto, sin configuración especial de API o cámara.

## 8. Observaciones y gaps

- El flujo de negocio de escaneo y canje de QR no está implementado; solo hay generación/visualización de QR.
- BeneficiosScreen usa el término Comercios Afiliados y navega a MerchantDetailScreen, pero el contenido de la tarjeta principal sigue siendo bastante visual y dependiente de datos del backend.
- MerchantDetailScreen contiene datos estáticos para dirección, horario, teléfono, mapa, llamada y compartir; esos botones solo muestran snackbars pendientes de integración.
- HistorialScreen es un placeholder y aclara que el backend local todavía no expone historial de canjes.
- NoticiasScreen usa navegación interna por estado local, no una ruta propia.
- CuentaScreen es un menú funcional, pero no tiene acciones conectadas para ayuda, historial o logout más allá del shell existente.
- ValidacionScreen no es un login genérico: obliga a usar usuarios de prueba hardcodeados.
- El login de ApiClient usa localhost:4000 hardcoded, aunque el resto del cliente sí respeta baseUrl para otras llamadas.
- ApiService.fetchMerchants imprime logs en consola y silencia errores de mapeo por comercio.
- Hay tratamiento de errores y estados de carga en casi todas las pantallas, pero algunos fallos se resuelven con fallback o snackbar y no con una UI dedicada.
- Se declaran paquetes como shared_preferences y lucide_icons en pubspec, pero en el código revisado no encontré uso directo.

Resumen ejecutivo:

- La app está bien encaminada como cliente REST con sesión persistida, noticias, notificaciones, perfil y catálogo de comercios/beneficios.
- El componente faltante principal para el caso de uso descrito es el escaneo de QR desde la cámara y la validación del canje contra backend.

## Cambios aplicados en esta iteración

- Se centralizó la URL del backend en `lib/config/env.dart` usando `API_BASE_URL` con fallback por defecto a `http://127.0.0.1:4000/api/mobile`.
- Se eliminó el hardcode del login en `ApiClient` y los tests quedaron alineados a la misma fuente de verdad.
- Se agregó `mobile_scanner` y se creó `ScanQrScreen` con lectura de cámara, envío de `qr_token` a `POST /benefits/redeem` y manejo de éxito, QR inválido y ya canjeado.
- Se agregaron permisos de `INTERNET` y `CAMERA` en el manifest principal de Android.
- Se generó la carpeta `ios/` con `flutter create . --platforms=ios` y se añadió `NSCameraUsageDescription` en `Info.plist`.
- `InicioScreen` y `BenefitDetailScreen` ahora exponen un acceso visible a escanear y canjear.
- `MerchantDetailScreen` dejó explícito qué acciones siguen no implementadas mediante estado deshabilitado y texto visible, sin snackbar engañoso.
- `HistorialScreen` dejó de ser un placeholder silencioso y ahora consulta un endpoint de historial de canjes; si el backend todavía no lo expone, muestra un mensaje claro de gap.
- `ValidacionScreen` dejó de depender de usuarios de prueba hardcodeados y ahora valida RUT con módulo 11 antes de delegar al backend.