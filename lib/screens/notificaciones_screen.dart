import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/notification_item.dart';
import '../services/api_service.dart';
import '../theme.dart';

class NotificacionesScreen extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<int>? onUnreadChanged;

  const NotificacionesScreen({
    super.key,
    required this.onBack,
    this.onUnreadChanged,
  });

  @override
  State<NotificacionesScreen> createState() => _NotificacionesScreenState();
}

class _NotificacionesScreenState extends State<NotificacionesScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  bool _isMarkingAll = false;
  String? _error;
  List<NotificationItem> _notifications = const [];

  int get _unreadCount => _notifications.where((n) => !n.read).length;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  String _formatDate(String raw) {
    if (raw.trim().isEmpty) return '';
    try {
      final parsed = DateTime.parse(raw).toLocal();
      return DateFormat('dd/MM/yyyy HH:mm').format(parsed);
    } catch (_) {
      return raw;
    }
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final notifications = await _apiService.fetchNotifications();
      if (!mounted) return;

      setState(() {
        _notifications = notifications;
      });
      widget.onUnreadChanged?.call(_unreadCount);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _markAsRead(NotificationItem item) async {
    if (item.read) return;

    final idx = _notifications.indexWhere((n) => n.id == item.id);
    if (idx < 0) return;

    setState(() {
      _notifications = [
        ..._notifications.sublist(0, idx),
        item.copyWith(read: true),
        ..._notifications.sublist(idx + 1),
      ];
    });
    widget.onUnreadChanged?.call(_unreadCount);

    try {
      await _apiService.markNotificationRead(item.id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _notifications = [
          ..._notifications.sublist(0, idx),
          item,
          ..._notifications.sublist(idx + 1),
        ];
      });
      widget.onUnreadChanged?.call(_unreadCount);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo marcar la notificacion.')),
      );
    }
  }

  Future<void> _markAllAsRead() async {
    if (_notifications.isEmpty || _unreadCount == 0) return;

    setState(() {
      _isMarkingAll = true;
      _notifications = _notifications.map((n) => n.copyWith(read: true)).toList();
    });
    widget.onUnreadChanged?.call(0);

    try {
      await _apiService.markAllNotificationsRead();
    } catch (_) {
      await _loadNotifications();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudieron marcar todas como leidas.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isMarkingAll = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PhColors.bg,
      appBar: AppBar(
        leading: IconButton(
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Volver',
        ),
        title: const Text(
          'Notificaciones',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: PhColors.blue,
        elevation: 0,
        actions: [
          TextButton(
            onPressed: (_isMarkingAll || _unreadCount == 0) ? null : _markAllAsRead,
            child: _isMarkingAll
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Marcar todas'),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: PhColors.blue));
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: PhColors.greyText),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadNotifications,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PhColors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    if (_notifications.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No tienes notificaciones por ahora.',
            textAlign: TextAlign.center,
            style: TextStyle(color: PhColors.greyText),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadNotifications,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _notifications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final n = _notifications[index];
          return Material(
            color: n.read ? Colors.white : const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _markAsRead(n),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 3),
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: n.read ? Colors.grey.shade400 : PhColors.blue,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            n.title,
                            style: TextStyle(
                              fontWeight: n.read ? FontWeight.w600 : FontWeight.w800,
                              color: Colors.black87,
                            ),
                          ),
                          if (n.body.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              n.body,
                              style: const TextStyle(color: PhColors.greyText),
                            ),
                          ],
                          if (n.createdAt.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              _formatDate(n.createdAt),
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
