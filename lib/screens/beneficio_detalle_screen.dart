import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/benefit.dart';
import 'scan_qr_screen.dart';

class BenefitDetailScreen extends StatefulWidget {
  final Benefit benefit;

  const BenefitDetailScreen({
    super.key,
    required this.benefit,
  });

  @override
  State<BenefitDetailScreen> createState() => _BenefitDetailScreenState();
}

class _BenefitDetailScreenState extends State<BenefitDetailScreen> {
  static const Color _primaryGreen = Color(0xFF0B6E4F);

  Timer? _countdownTimer;
  bool _showQrOverlay = false;
  Duration _remaining = Duration.zero;
  DateTime? _expiresAt;
  String _qrPayload = '';

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u');
  }

  bool get _isPizzeriaRoma {
    final combined = _normalize(
      '${widget.benefit.title} ${widget.benefit.merchantName}',
    );
    return combined.contains('pizzeria roma') ||
        (combined.contains('pizzeria') && combined.contains('roma'));
  }

  String get _merchantName {
    if (widget.benefit.merchantName.trim().isNotEmpty) {
      return widget.benefit.merchantName.trim();
    }
    if (widget.benefit.title.trim().isNotEmpty) {
      return widget.benefit.title.trim();
    }
    return 'Pizzeria Roma';
  }

  String get _benefitText {
    if (_isPizzeriaRoma) {
      return '25% de descuento en el total de la cuenta. No acumulable.';
    }
    return widget.benefit.discount.trim().isEmpty
        ? 'Beneficio especial disponible para socios activos.'
        : '${widget.benefit.discount.trim()} en el total de la cuenta. No acumulable.';
  }

  String get _conditionsText {
    if (widget.benefit.fechaFin?.trim().isNotEmpty == true) {
      return 'Valido hasta ${widget.benefit.fechaFin!.trim()}. Un canje por dia.';
    }
    return 'Valido para consumo en local y retiro. Un canje por dia.';
  }

  void _startQrFlow() {
    _countdownTimer?.cancel();

    final now = DateTime.now();
    _expiresAt = now.add(const Duration(minutes: 15));
    _remaining = const Duration(minutes: 14, seconds: 59);
    _qrPayload = _buildQrPayload(now);

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _expiresAt == null) return;
      final diff = _expiresAt!.difference(DateTime.now());
      if (diff <= Duration.zero) {
        setState(() {
          _remaining = Duration.zero;
        });
        _countdownTimer?.cancel();
        return;
      }
      setState(() {
        _remaining = diff;
      });
    });

    setState(() {
      _showQrOverlay = true;
    });
  }

  String _buildQrPayload(DateTime now) {
    final randomSuffix = Random().nextInt(999999).toString().padLeft(6, '0');
    return [
      'benefitId=${widget.benefit.id}',
      'merchant=$_merchantName',
      'issuedAt=${now.toIso8601String()}',
      'nonce=$randomSuffix',
    ].join('|');
  }

  void _closeQrOverlay() {
    _countdownTimer?.cancel();
    setState(() {
      _showQrOverlay = false;
      _remaining = Duration.zero;
    });
  }

  String _formatRemaining(Duration value) {
    final safe = value.isNegative ? Duration.zero : value;
    final minutes = safe.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = safe.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F7),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeroImage(),
                        const SizedBox(height: 16),
                        _buildMerchantSummary(),
                        const SizedBox(height: 12),
                        _buildInfoSection(
                          icon: Icons.percent_rounded,
                          title: 'Beneficio',
                          content: _benefitText,
                        ),
                        const SizedBox(height: 12),
                        _buildLocationSection(),
                        const SizedBox(height: 12),
                        _buildInfoSection(
                          icon: Icons.access_time_filled_rounded,
                          title: 'Horario',
                          content: 'Lunes a Viernes 12:00 - 20:00.',
                        ),
                        const SizedBox(height: 12),
                        _buildInfoSection(
                          icon: Icons.description_rounded,
                          title: 'Terminos y Condiciones',
                          content: _conditionsText,
                        ),
                        const SizedBox(height: 96),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_showQrOverlay) _buildQrOverlay(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ElevatedButton(
                onPressed: _startQrFlow,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryGreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Generar QR temporal',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'El canje real se realiza escaneando un QR con la cámara y validándolo contra el backend.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF667085),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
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
                    foregroundColor: _primaryGreen,
                    side: const BorderSide(color: _primaryGreen),
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMerchantSummary() {
    final category = widget.benefit.category.trim().isEmpty
        ? 'General'
        : widget.benefit.category.trim();
    final title = widget.benefit.title.trim().isEmpty
        ? 'Beneficio disponible'
        : widget.benefit.title.trim();
    final description = widget.benefit.description.trim().isEmpty
        ? 'Presenta tu tarjeta digital para aplicar el descuento.'
        : widget.benefit.description.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EEF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _merchantName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            category,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0B6E4F),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF111827),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              fontSize: 14,
              color: Color(0xFF475467),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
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
              'Detalle de Beneficio',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _buildHeroImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: Image.network(
          'https://images.unsplash.com/photo-1513104890138-7c749659a591?auto=format&fit=crop&w=1400&q=80',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: const Color(0xFFDCE7DB),
              alignment: Alignment.center,
              child: const Icon(
                Icons.local_pizza_outlined,
                size: 72,
                color: _primaryGreen,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLocationSection() {
    return _buildInfoSection(
      icon: Icons.location_on_rounded,
      title: 'Ubicacion',
      content: 'Calle Principal 123, Padre Hurtado.',
      extra: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Container(
          height: 92,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [Color(0xFFE7EEF0), Color(0xFFD8E3E7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 16,
                left: 10,
                right: 10,
                child: Container(height: 4, color: Colors.white54),
              ),
              Positioned(
                top: 44,
                left: 16,
                right: 16,
                child: Container(height: 4, color: Colors.white54),
              ),
              const Center(
                child: Icon(
                  Icons.place_rounded,
                  color: Color(0xFF0F9D58),
                  size: 30,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection({
    required IconData icon,
    required String title,
    required String content,
    Widget? extra,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE9EEF0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _primaryGreen, size: 22),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF111827),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(
              color: Color(0xFF475467),
              fontSize: 14,
              height: 1.35,
            ),
          ),
          if (extra != null) extra,
        ],
      ),
    );
  }

  Widget _buildQrOverlay() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: _closeQrOverlay,
        child: Stack(
          children: [
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(
                color: Colors.black.withValues(alpha: 0.22),
              ),
            ),
            Center(
              child: GestureDetector(
                onTap: () {},
                child: Container(
                  width: 320,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26000000),
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Align(
                        alignment: Alignment.topRight,
                        child: InkWell(
                          onTap: _closeQrOverlay,
                          borderRadius: BorderRadius.circular(999),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.close, size: 20),
                          ),
                        ),
                      ),
                      QrImageView(
                        data: _qrPayload,
                        version: QrVersions.auto,
                        size: 210,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Color(0xFF111827),
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Valido por:',
                        style: TextStyle(
                          color: Color(0xFF667085),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatRemaining(_remaining),
                        style: const TextStyle(
                          color: _primaryGreen,
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Muestra este codigo en caja al pagar',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF344054),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextButton(
                        onPressed: _closeQrOverlay,
                        child: const Text(
                          'Cerrar',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
