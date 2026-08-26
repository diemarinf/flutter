import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/api_client.dart';
import '../services/api_service.dart';
import '../theme.dart';

enum _ScanState {
  scanning,
  success,
  invalidQr,
  alreadyRedeemed,
  error,
}

class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key, this.deepLinkToken});

  /// Token recibido por deep link (tarjetavecino://redeem?token=...); si viene, no se abre la cámara.
  final String? deepLinkToken;

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final ApiService _apiService = ApiService();
  MobileScannerController? _controller;

  _ScanState _state = _ScanState.scanning;
  bool _processing = false;
  String _title = 'Escanea el QR del beneficio';
  String _message = 'Apunta la cámara al código QR para canjear el beneficio.';
  String? _merchantName;
  String? _benefitName;

  bool get _cameraMode => widget.deepLinkToken == null;

  @override
  void initState() {
    super.initState();
    if (_cameraMode) {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        facing: CameraFacing.back,
      );
    } else {
      _title = 'Validando beneficio';
      _message = 'Estamos confirmando el canje con el sistema municipal.';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        redeemToken(widget.deepLinkToken!);
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _handleDetect(BarcodeCapture capture) async {
    if (_processing || _state != _ScanState.scanning) return;

    final qrToken = capture.barcodes
        .map((barcode) => barcode.rawValue?.trim())
        .firstWhere((value) => value != null && value.isNotEmpty, orElse: () => null);

    if (qrToken == null || qrToken.isEmpty) {
      return;
    }

    if (qrToken.startsWith('PH-SUC-')) {
      await _controller?.stop();
      if (!mounted) return;
      Navigator.of(context).pop(qrToken);
      return;
    }

    await _controller?.stop();
    await redeemToken(qrToken);
  }

  /// Punto de entrada común: canjea un token venga de la cámara o de un deep link.
  Future<void> redeemToken(String rawToken) async {
    final qrToken = _extractToken(rawToken);
    if (qrToken.isEmpty || _processing) return;

    setState(() {
      _processing = true;
    });

    try {
      final decoded = await _apiService.redeemBenefitQr(qrToken);
      final data = _unwrapMap(decoded);

      setState(() {
        _state = _ScanState.success;
        _merchantName = _firstString(data, const [
          'merchant_name',
          'merchantName',
          'merchant',
          'comercio_nombre',
          'store_name',
        ]);
        _benefitName = _firstString(data, const [
          'benefit_title',
          'benefitTitle',
          'benefit_name',
          'title',
          'beneficio_nombre',
        ]);

        _merchantName ??= 'Comercio afiliado';
        _benefitName ??= 'Beneficio canjeado';
        _title = 'Canje confirmado';
        _message = 'El backend validó el QR y registró el canje.';
      });
    } on ApiException catch (e) {
      setState(() {
        if (e.statusCode == 404) {
          _state = _ScanState.invalidQr;
          _title = 'QR inválido';
          _message = 'El código escaneado no existe o no pertenece a un beneficio válido.';
        } else if (e.statusCode == 409) {
          _state = _ScanState.alreadyRedeemed;
          _title = 'Ya canjeado';
          _message = 'Este beneficio ya fue canjeado previamente.';
        } else {
          _state = _ScanState.error;
          _title = 'No se pudo canjear';
          _message = e.message;
        }
      });
    } catch (e) {
      setState(() {
        _state = _ScanState.error;
        _title = 'No se pudo canjear';
        _message = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
        });
      }
    }
  }

  /// Acepta el token plano o un deep link tarjetavecino://redeem?token=...
  String _extractToken(String raw) {
    final value = raw.trim();
    final uri = Uri.tryParse(value);
    if (uri != null && uri.scheme == 'tarjetavecino') {
      return (uri.queryParameters['token'] ?? '').trim();
    }
    return value;
  }

  Map<String, dynamic> _unwrapMap(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final nestedCandidates = [decoded['data'], decoded['result']];
      for (final candidate in nestedCandidates) {
        if (candidate is Map<String, dynamic>) {
          return _unwrapMap(candidate);
        }
        if (candidate is Map) {
          return _unwrapMap(Map<String, dynamic>.from(candidate));
        }
      }
      return decoded;
    }

    if (decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }

    return <String, dynamic>{};
  }

  String? _firstString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value == null) continue;
      final text = value.toString().trim();
      if (text.isNotEmpty) {
        return text;
      }
    }
    return null;
  }

  Future<void> _restartScan() async {
    if (!_cameraMode) {
      Navigator.of(context).maybePop();
      return;
    }

    setState(() {
      _state = _ScanState.scanning;
      _merchantName = null;
      _benefitName = null;
      _title = 'Escanea el QR del beneficio';
      _message = 'Apunta la cámara al código QR para canjear el beneficio.';
    });
    await _controller?.start();
  }

  @override
  Widget build(BuildContext context) {
    final isScanning = _state == _ScanState.scanning;
    final controller = _controller;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _cameraMode ? 'Escanear y canjear' : 'Canje de beneficio',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          if (controller != null)
            Positioned.fill(
              child: MobileScanner(
                controller: controller,
                onDetect: _handleDetect,
                errorBuilder: (context, error, child) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No se pudo abrir la cámara. Verifica permisos y vuelve a intentar.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                            ),
                      ),
                    ),
                  );
                },
              ),
            ),
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.28),
            ),
          ),
          if (_cameraMode)
            Center(
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white, width: 2.2),
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Text(
                    _title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFE5E7EB),
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                  const Spacer(),
                  if (!isScanning)
                    _ResultCard(
                      state: _state,
                      merchantName: _merchantName,
                      benefitName: _benefitName,
                    ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _processing ? null : _restartScan,
                    icon: _processing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(_cameraMode
                            ? Icons.qr_code_scanner_outlined
                            : Icons.check_outlined),
                    label: Text(
                      !_cameraMode
                          ? 'Cerrar'
                          : isScanning
                              ? 'Volver a escanear'
                              : 'Escanear de nuevo',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: PhColors.green,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.state,
    required this.merchantName,
    required this.benefitName,
  });

  final _ScanState state;
  final String? merchantName;
  final String? benefitName;

  @override
  Widget build(BuildContext context) {
    final isSuccess = state == _ScanState.success;
    final isWarning = state == _ScanState.invalidQr || state == _ScanState.alreadyRedeemed;
    final backgroundColor = isSuccess
        ? const Color(0xFFE8F5E9)
        : isWarning
            ? const Color(0xFFFFF4E5)
            : const Color(0xFFFDECEC);
    final iconColor = isSuccess
        ? PhColors.green
        : isWarning
            ? const Color(0xFFD97706)
            : PhColors.red;
    final icon = isSuccess
        ? Icons.check_circle_outline
        : isWarning
            ? Icons.info_outline
            : Icons.error_outline;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isSuccess
                      ? 'Canje exitoso'
                      : state == _ScanState.alreadyRedeemed
                          ? 'Beneficio ya canjeado'
                          : state == _ScanState.invalidQr
                              ? 'QR inválido'
                              : 'Error al canjear',
                  style: TextStyle(
                    color: iconColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                if (isSuccess) ...[
                  Text(
                    merchantName ?? 'Comercio afiliado',
                    style: const TextStyle(
                      color: Color(0xFF111827),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    benefitName ?? 'Beneficio canjeado',
                    style: const TextStyle(
                      color: Color(0xFF374151),
                    ),
                  ),
                ] else
                  const Text(
                    'Vuelve a escanear un QR válido para continuar.',
                    style: TextStyle(color: Color(0xFF374151)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}