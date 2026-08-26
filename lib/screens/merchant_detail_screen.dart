import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/benefit.dart';
import '../services/api_service.dart';
import '../theme.dart';
import 'tarjeta_screen.dart';

class MerchantDetailScreen extends StatefulWidget {
  final String merchantId;
  final String merchantName;
  final String category;
  final List<Benefit> benefits;
  final Benefit initialBenefit;
  final bool initialFavorite;
  final String address;
  final String phone;
  final double? latitude;
  final double? longitude;

  const MerchantDetailScreen({
    super.key,
    required this.merchantId,
    required this.merchantName,
    required this.category,
    required this.benefits,
    required this.initialBenefit,
    this.initialFavorite = false,
    this.address = '',
    this.phone = '',
    this.latitude,
    this.longitude,
  });

  factory MerchantDetailScreen.fromBenefit({
    required Benefit benefit,
    required List<Benefit> benefits,
    bool isFavorite = false,
    String? address,
    String? phone,
    double? latitude,
    double? longitude,
  }) {
    final merchantName = benefit.merchantName.trim().isNotEmpty
        ? benefit.merchantName.trim()
        : benefit.title.trim();
    final merchantId = benefit.merchantId.trim().isNotEmpty
        ? benefit.merchantId.trim()
        : merchantName;

    return MerchantDetailScreen(
      merchantId: merchantId,
      merchantName: merchantName,
      category:
          benefit.category.trim().isEmpty ? 'General' : benefit.category.trim(),
      benefits: benefits,
      initialBenefit: benefit,
      initialFavorite: isFavorite,
      address: address ?? '',
      phone: phone ?? '',
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  State<MerchantDetailScreen> createState() => _MerchantDetailScreenState();
}

class _MerchantDetailScreenState extends State<MerchantDetailScreen> {
  static const Color _primaryGreen = Color(0xFF0B6E4F);
  static const Color _softBg = Color(0xFFF4F7F8);

  final ApiService _apiService = ApiService();
  late Benefit _activeBenefit;
  late bool _isFavorite;
  bool _requestingApproval = false;

  @override
  void initState() {
    super.initState();
    _activeBenefit = widget.initialBenefit;
    _isFavorite = widget.initialFavorite;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _softBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(),
                    const SizedBox(height: 18),
                    _buildInfoCard(),
                    const SizedBox(height: 18),
                    const Text(
                      'Beneficios disponibles para ti',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...widget.benefits.map(_buildBenefitItem),
                    const SizedBox(height: 90),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TarjetaScreen(onBack: () => Navigator.of(context).pop()),
                      ),
                    );
                  },
                  icon: const Icon(Icons.badge_outlined),
                  label: const Text('Mostrar mi Tarjeta Vecino / Código QR'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PhColors.blue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 4,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _requestingApproval ? null : _startApprovalFlow,
                  icon: const Icon(Icons.percent_rounded),
                  label: const Text('Solicitar beneficio'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionButton(
                      icon: Icons.map_outlined,
                      label: 'Ver ubicacion',
                      onTap: _mapQuery().isEmpty ? null : _openMap,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickActionButton(
                      icon: Icons.phone_outlined,
                      label: 'Llamar',
                      onTap: _normalizedPhone().isEmpty ? null : _callMerchant,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _QuickActionButton(
                      icon: Icons.share_outlined,
                      label: 'Compartir',
                      onTap: _shareMerchant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: _primaryGreen,
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            tooltip: 'Volver',
          ),
          const Expanded(
            child: Text(
              'Comercio adherido',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() => _isFavorite = !_isFavorite);
            },
            icon: Icon(
              _isFavorite ? Icons.favorite : Icons.favorite_border,
              color: Colors.white,
            ),
            tooltip:
                _isFavorite ? 'Quitar de favoritos' : 'Agregar a favoritos',
          ),
        ],
      ),
    );
  }

  Widget _buildHero() {
    return Column(
      children: [
        ClipRRect(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(24)),
          child: SizedBox(
            width: double.infinity,
            height: 182,
            child: Image.network(
              'https://images.unsplash.com/photo-1542838132-92c53300491e?auto=format&fit=crop&w=1200&q=80',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: const Color(0xFFCBD5E1),
                child: const Icon(Icons.storefront_outlined, size: 64),
              ),
            ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -24),
          child: Column(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 30,
                  backgroundColor: const Color(0xFFE5F6EC),
                  child: Text(
                    _merchantInitials(widget.merchantName),
                    style: const TextStyle(
                      color: _primaryGreen,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.merchantName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF111827),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.category,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4B5563),
                ),
              ),
              const SizedBox(height: 4),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.star_rounded, size: 18, color: Color(0xFFF59E0B)),
                  SizedBox(width: 4),
                  Text(
                    '4.6 (128)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF374151),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Column(
        children: [
          _InfoRow(
            icon: Icons.location_on_outlined,
            title: 'Direccion',
            value: widget.address.trim().isEmpty
                ? 'Direccion no disponible'
                : widget.address.trim(),
            trailing: TextButton(
              onPressed: _mapQuery().isEmpty ? null : _openMap,
              child: const Text('Ver ubicacion'),
            ),
          ),
          const SizedBox(height: 10),
          const _InfoRow(
            icon: Icons.access_time_rounded,
            title: 'Horario',
            value: 'Lunes a Viernes 09:00 - 19:00',
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.phone_outlined,
            title: 'Telefono',
            value: widget.phone.trim().isEmpty
                ? 'Telefono no disponible'
                : widget.phone.trim(),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitItem(Benefit benefit) {
    final isActive = benefit.id == _activeBenefit.id;
    final title = benefit.title.trim().isEmpty
        ? 'Beneficio disponible'
        : benefit.title.trim();
    final description = benefit.description.trim().isEmpty
        ? 'Condiciones disponibles al seleccionar este beneficio.'
        : benefit.description.trim();
    final discount = benefit.discount.trim().isEmpty
      ? 'Descuento no informado'
      : benefit.discount.trim();
    final status = benefit.status.trim().isEmpty
      ? 'Estado no informado'
      : benefit.status.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () {
          setState(() {
            _activeBenefit = benefit;
          });
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFFEFFAF3) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color:
                  isActive ? const Color(0xFF1D9A5A) : const Color(0xFFE5E7EB),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Color(0xFFDDF5E7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.local_offer_outlined,
                  size: 20,
                  color: _primaryGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Descuento: $discount',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0B6E4F),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Estado: $status',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1D9A5A),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Disponible',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _merchantInitials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'CM';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts[1].substring(0, 1)}'
        .toUpperCase();
  }

  Future<void> _startApprovalFlow() async {
    setState(() => _requestingApproval = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 16),
            CircularProgressIndicator(color: _primaryGreen),
            SizedBox(height: 24),
            Text(
              'Enviando solicitud al comercio...',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Esperando aprobación en caja',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF6B7280), fontSize: 14),
            ),
            SizedBox(height: 16),
          ],
        ),
      ),
    );

    try {
      final approved = await _apiService.requestBenefitApproval(_activeBenefit.id, widget.merchantId);
      if (!mounted) return;
      
      Navigator.of(context).pop(); // Cerrar modal de carga

      if (approved) {
        _showSuccessScreen();
      } else {
        _showErrorScreen('El comercio ha rechazado la solicitud o hubo un error en la comunicación.');
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      _showErrorScreen('No se pudo procesar la solicitud. Intenta nuevamente.');
    } finally {
      if (mounted) {
        setState(() => _requestingApproval = false);
      }
    }
  }

  void _showSuccessScreen() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, _, __) => Scaffold(
        backgroundColor: const Color(0xFF008A4B),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline, color: Colors.white, size: 100),
                const SizedBox(height: 32),
                const Text(
                  '¡Beneficio Aprobado!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Muestra este ticket en caja para aplicar tu descuento',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF008A4B),
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Cerrar Ticket', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showErrorScreen(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Solicitud rechazada'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  String _mapQuery() {
    if (widget.latitude != null && widget.longitude != null) {
      return '${widget.latitude},${widget.longitude}';
    }
    return widget.address.trim();
  }

  String _normalizedPhone() {
    return widget.phone.replaceAll(RegExp(r'\s+'), '').trim();
  }

  Future<void> _openMap() async {
    final query = _mapQuery();
    if (query.isEmpty) return;

    final isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final uri = isIos
        ? Uri.parse('http://maps.apple.com/?q=${Uri.encodeComponent(query)}')
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
          );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _callMerchant() async {
    final phone = _normalizedPhone();
    if (phone.isEmpty) return;

    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _shareMerchant() async {
    final safeAddress = widget.address.trim().isEmpty
        ? 'direccion no disponible'
        : widget.address.trim();

    final text =
        'Mira los beneficios de ${widget.merchantName} en la app de Padre Hurtado: ${widget.merchantName}, $safeAddress';
    await Share.share(text);
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Widget? trailing;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFF0B6E4F)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4B5563),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF111827),
                ),
              ),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: enabled ? const Color(0xFFF3F4F6) : const Color(0xFFF9FAFB),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: enabled ? Colors.transparent : const Color(0xFFE5E7EB),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: enabled ? PhColors.blue : const Color(0xFF9CA3AF)),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Color(0xFF374151),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
