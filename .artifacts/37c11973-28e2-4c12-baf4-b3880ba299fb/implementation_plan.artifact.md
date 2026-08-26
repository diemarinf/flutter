# Plan para corregir advertencias y errores en `main.dart`

Se realizarán mejoras en la navegación, gestión de estado y consistencia visual en `lib/main.dart`.

## Cambios Propuestos

### [Componente Principal]

#### [MODIFY] [main.dart](file:///C:/Users/Usuario/Desktop/tarjeta-vecino-digital/flutter_app/lib/main.dart)
- Unificar colores de navegación con `PhColors` para mantener la consistencia con el sistema de diseño.
- Mejorar la lógica en `didChangeDependencies` para asegurar que las actualizaciones de estado sean atómicas y evitar llamadas redundantes a `setState`.
- Corregir posibles advertencias de linter relacionadas con el uso de `context.watch` fuera de `build` (cambiando a `Provider.of` si es necesario para mayor claridad, aunque `watch` funciona, es propenso a errores en ciclos de vida).
- Asegurar que el contador de notificaciones se limpie correctamente al cerrar sesión.

## Plan de Verificación

### Pruebas Manuales
- Verificar que el flujo de inicio de sesión y redirección a `shell` funcione correctamente.
- Validar que los deep links de canje (`tarjetavecino://redeem?token=...`) abran la pantalla de escaneo correctamente.
- Confirmar que al cerrar sesión el contador de notificaciones se resetee y se redirija a la pantalla de validación.
