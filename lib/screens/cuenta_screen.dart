import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/session_provider.dart';
import '../theme.dart';

class CuentaScreen extends StatelessWidget {
  const CuentaScreen({
    super.key,
    required this.unreadNotifications,
    required this.onOpenMisDatos,
    required this.onOpenFavoritos,
    required this.onOpenNotificaciones,
    required this.onOpenHistorial,
    required this.onOpenAyuda,
    required this.onLogout,
  });

  final int unreadNotifications;
  final VoidCallback onOpenMisDatos;
  final VoidCallback onOpenFavoritos;
  final VoidCallback onOpenNotificaciones;
  final VoidCallback onOpenHistorial;
  final VoidCallback onOpenAyuda;
  final Future<void> Function() onLogout;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Cerrar sesión'),
          content: const Text('¿Seguro que deseas cerrar tu sesión?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().user;
    final isActive = (user?.status ?? 'activo').toLowerCase() == 'activo';

    return Scaffold(
      backgroundColor: PhColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: PhColors.blue,
        elevation: 0,
        title: const Text(
          'Mi Cuenta',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFFE6EDF7),
                  child: Text(
                    (user?.firstName.isNotEmpty == true ? user!.firstName[0] : 'V').toUpperCase(),
                    style: const TextStyle(
                      color: PhColors.blue,
                      fontWeight: FontWeight.w900,
                      fontSize: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'Vecino Activo',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID Vecinal: ${user?.vecinoId ?? 'No disponible'}',
                        style: const TextStyle(color: PhColors.greyText, fontSize: 12),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'RUT: ${user?.rut ?? 'No disponible'}',
                        style: const TextStyle(color: PhColors.greyText, fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            isActive ? Icons.check_circle : Icons.cancel,
                            size: 14,
                            color: isActive ? PhColors.green : PhColors.red,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isActive ? 'Vecino Activo' : 'Vecino Inactivo',
                            style: TextStyle(
                              color: isActive ? PhColors.green : PhColors.red,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _MenuTile(
            icon: Icons.person_outline,
            label: 'Mis Datos',
            onTap: onOpenMisDatos,
          ),
          _MenuTile(
            icon: Icons.favorite_border,
            label: 'Favoritos',
            onTap: onOpenFavoritos,
          ),
          _MenuTile(
            icon: Icons.notifications_none,
            label: 'Notificaciones',
            trailing: unreadNotifications > 0
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53E3E),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      unreadNotifications.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                : null,
            onTap: onOpenNotificaciones,
          ),
          _MenuTile(
            icon: Icons.receipt_long_outlined,
            label: 'Historial de Canjes',
            onTap: onOpenHistorial,
          ),
          _MenuTile(
            icon: Icons.help_outline,
            label: 'Ayuda / Preguntas Frecuentes',
            onTap: onOpenAyuda,
          ),
          const SizedBox(height: 8),
          _MenuTile(
            icon: Icons.logout,
            label: 'Cerrar Sesión',
            iconColor: PhColors.red,
            textColor: PhColors.red,
            onTap: () => _confirmLogout(context),
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailing,
    this.iconColor,
    this.textColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Widget? trailing;
  final Color? iconColor;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(icon, color: iconColor ?? const Color(0xFF4B5563)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: textColor ?? const Color(0xFF111827),
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
                if (trailing != null) const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
