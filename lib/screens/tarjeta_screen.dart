import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../services/api_service.dart';
import '../theme.dart';

class TarjetaScreen extends StatefulWidget {
  final VoidCallback onBack;

  const TarjetaScreen({super.key, required this.onBack});

  @override
  State<TarjetaScreen> createState() => _TarjetaScreenState();
}

class _TarjetaScreenState extends State<TarjetaScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  bool _isRegenerating = false;
  String? _error;
  CardViewData? _card;

  @override
  void initState() {
    super.initState();
    _loadCard();
  }

  Future<void> _loadCard() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await _apiService.fetchCard();
      if (!mounted) return;

      setState(() {
        _card = CardViewData.fromJson(response);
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

  Future<void> _regenerateQr() async {
    setState(() {
      _isRegenerating = true;
      _error = null;
    });

    try {
      final response = await _apiService.regenerateCardQr();
      if (!mounted) return;

      final updated = CardViewData.fromJson(response);
      setState(() {
        _card = _card?.mergeWith(updated) ?? updated;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isRegenerating = false;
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
          'Tarjeta Vecino Digital',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: PhColors.blue,
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: PhColors.blue),
      );
    }

    if (_error != null && _card == null) {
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
                onPressed: _loadCard,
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

    final card = _card;
    if (card == null) {
      return const Center(
        child: Text(
          'No se pudo cargar la tarjeta',
          style: TextStyle(color: PhColors.greyText),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              colors: [PhColors.blue, Color(0xFF0A4F9B)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tarjeta Vecino Digital',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              _infoItem('Nombre', card.nombreCompleto),
              _infoItem('Vecino ID', card.vecinoId),
              _infoItem('Estado', card.estadoTarjeta),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              const Text(
                'Codigo QR de validacion',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(10),
                child: QrImageView(
                  data: card.qrToken,
                  version: QrVersions.auto,
                  size: 210,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Escanea para validar tu tarjeta.',
                style: TextStyle(
                  color: PhColors.greyText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isRegenerating ? null : _regenerateQr,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PhColors.green,
                    foregroundColor: Colors.white,
                  ),
                  icon: _isRegenerating
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.refresh),
                  label: Text(_isRegenerating ? 'Regenerando...' : 'Regenerar QR'),
                ),
              ),
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: PhColors.red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: PhColors.red.withValues(alpha: 0.35)),
            ),
            child: Text(
              _error!,
              style: const TextStyle(
                color: PhColors.red,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _infoItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 88,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CardViewData {
  final String nombreCompleto;
  final String vecinoId;
  final String estadoTarjeta;
  final String qrToken;

  const CardViewData({
    required this.nombreCompleto,
    required this.vecinoId,
    required this.estadoTarjeta,
    required this.qrToken,
  });

  factory CardViewData.fromJson(Map<String, dynamic> json) {
    final fullName = (json['nombre_completo'] ?? json['fullName'] ?? '').toString();
    final neighborId = (json['vecino_id'] ?? json['vecinoId'] ?? '').toString();
    final status = (json['estado_tarjeta'] ?? json['status'] ?? '').toString();
    final qr = (json['qrToken'] ?? json['qr_token'] ?? json['token'] ?? '').toString();

    return CardViewData(
      nombreCompleto: fullName,
      vecinoId: neighborId,
      estadoTarjeta: status,
      qrToken: qr,
    );
  }

  CardViewData mergeWith(CardViewData other) {
    return CardViewData(
      nombreCompleto: other.nombreCompleto.isNotEmpty ? other.nombreCompleto : nombreCompleto,
      vecinoId: other.vecinoId.isNotEmpty ? other.vecinoId : vecinoId,
      estadoTarjeta: other.estadoTarjeta.isNotEmpty ? other.estadoTarjeta : estadoTarjeta,
      qrToken: other.qrToken.isNotEmpty ? other.qrToken : qrToken,
    );
  }
}
