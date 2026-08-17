import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/news_item.dart';
import '../providers/session_provider.dart';
import '../services/api_service.dart';
import 'scan_qr_screen.dart';
import '../theme.dart';

class InicioScreen extends StatefulWidget {
  const InicioScreen({
    super.key,
    required this.unreadNotifications,
    required this.loadingUnread,
    required this.onOpenNotifications,
    required this.onOpenBenefits,
    required this.onOpenHistory,
    required this.onOpenNews,
  });

  final int unreadNotifications;
  final bool loadingUnread;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenBenefits;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenNews;

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  String? _error;
  _InicioCardData? _card;
  NewsItem _latestNews = NewsItem.fallbackLatest;

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait<dynamic>([
        _apiService.fetchCard(),
        _apiService.fetchLatestNews(),
      ]);
      if (!mounted) return;

      setState(() {
        _card = _InicioCardData.fromJson(results[0] as Map<String, dynamic>);
        _latestNews = results[1] as NewsItem;
      });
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

  String _formatDate(String raw) {
    try {
      final parsed = DateTime.parse(raw);
      return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().user;
    final greetingName = user?.firstName.isNotEmpty == true ? user!.firstName : 'Benjamín';
    final activeUserName = user?.fullName.isNotEmpty == true ? user!.fullName : 'Benjamín Muñoz Navarro';
    final activeVecinoId = user?.vecinoId.isNotEmpty == true ? user!.vecinoId : (_card?.vecinoId ?? 'PH-2026-45821');
    final validUntil = user?.validUntil.isNotEmpty == true ? _formatDate(user!.validUntil) : '31/12/2026';
    final card = _card;

    return Scaffold(
      backgroundColor: PhColors.bg,
      body: RefreshIndicator(
        onRefresh: _loadDashboard,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              color: const Color(0xFF003399),
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
              child: SafeArea(
                bottom: false,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hola, $greetingName',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '¡Qué bueno tenerte aquí!',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFFDCE8FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: widget.onOpenNotifications,
                      borderRadius: BorderRadius.circular(20),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.notifications_none, color: Colors.white, size: 28),
                            if (widget.loadingUnread)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.all(2),
                                    child: CircularProgressIndicator(strokeWidth: 1.6),
                                  ),
                                ),
                              )
                            else if (widget.unreadNotifications > 0)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE53E3E),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: const Color(0xFF003399), width: 2),
                                  ),
                                  child: Text(
                                    widget.unreadNotifications.toString(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Transform.translate(
              offset: const Offset(0, -18),
              child: Container(
                decoration: const BoxDecoration(
                  color: PhColors.bg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: Column(
                  children: [
                    if (_isLoading && card == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Center(
                          child: CircularProgressIndicator(color: PhColors.blue),
                        ),
                      )
                    else if (_error != null && card == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: _ErrorPanel(error: _error!, onRetry: _loadDashboard),
                      )
                    else if (card != null) ...[
                      _DashboardCard(
                        userName: activeUserName,
                        vecinoId: activeVecinoId,
                        validUntil: validUntil,
                        qrToken: card.qrToken,
                        estadoTarjeta: card.estadoTarjeta,
                        onOpenBenefits: widget.onOpenBenefits,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionButton(
                              label: 'Beneficios',
                              icon: Icons.confirmation_number_outlined,
                              backgroundColor: const Color(0xFFE8F5E9),
                              iconColor: const Color(0xFF008A4B),
                              onTap: widget.onOpenBenefits,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionButton(
                              label: 'Historial',
                              icon: Icons.receipt_long_outlined,
                              backgroundColor: const Color(0xFFE8F5E9),
                              iconColor: const Color(0xFF008A4B),
                              onTap: widget.onOpenHistory,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionButton(
                              label: 'Noticias',
                              icon: Icons.newspaper_outlined,
                              backgroundColor: const Color(0xFFE3F2FD),
                              iconColor: const Color(0xFF003399),
                              onTap: widget.onOpenNews,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ScanQrScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.qr_code_scanner_outlined),
                          label: const Text('Escanear y canjear'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF003399),
                            side: const BorderSide(color: Color(0xFF003399)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Última noticia',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF111827),
                              ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      _LatestNewsCard(
                        news: _latestNews,
                        onTap: widget.onOpenNews,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.userName,
    required this.vecinoId,
    required this.validUntil,
    required this.qrToken,
    required this.estadoTarjeta,
    required this.onOpenBenefits,
  });

  final String userName;
  final String vecinoId;
  final String validUntil;
  final String qrToken;
  final String estadoTarjeta;
  final VoidCallback onOpenBenefits;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TARJETA VECINO DIGITAL',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: Color(0xFF003399),
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Image.asset(
                'assets/images/logo-ph.png',
                width: 46,
                height: 46,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'ID Vecinal: $vecinoId',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.check_circle, size: 14, color: Color(0xFF008A4B)),
                        const SizedBox(width: 4),
                        Text(
                          estadoTarjeta.toLowerCase() == 'activo' ? 'Vecino Activo' : estadoTarjeta,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF008A4B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Vigente hasta $validUntil',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Center(
              child: QrImageView(
                data: qrToken,
                version: QrVersions.auto,
                size: 150,
                backgroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: onOpenBenefits,
            child: const Text(
              'Ver mis beneficios >',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF003399),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: iconColor, size: 27),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Color(0xFF374151),
            ),
          ),
        ],
      ),
    );
  }
}

class _LatestNewsCard extends StatelessWidget {
  const _LatestNewsCard({
    required this.news,
    required this.onTap,
  });

  final NewsItem news;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFF0F1F3)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  news.imagePath,
                  width: 82,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 82,
                    height: 64,
                    color: const Color(0xFFE5E7EB),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      news.title.toUpperCase(),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Leer más >',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF003399),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: PhColors.greyText,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: onRetry,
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
}

class _InicioCardData {
  const _InicioCardData({
    required this.qrToken,
    required this.vecinoId,
    required this.nombreCompleto,
    required this.estadoTarjeta,
  });

  final String qrToken;
  final String vecinoId;
  final String nombreCompleto;
  final String estadoTarjeta;

  factory _InicioCardData.fromJson(Map<String, dynamic> json) {
    return _InicioCardData(
      qrToken: (json['qrToken'] ?? json['qr_token'] ?? '').toString(),
      vecinoId: (json['vecino_id'] ?? json['vecinoId'] ?? '').toString(),
      nombreCompleto: (json['nombre_completo'] ?? json['fullName'] ?? '').toString(),
      estadoTarjeta: (json['estado_tarjeta'] ?? json['status'] ?? '').toString(),
    );
  }
}
