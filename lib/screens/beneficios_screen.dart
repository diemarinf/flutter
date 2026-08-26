import 'package:flutter/material.dart';

import '../models/benefit.dart';
import '../models/merchant.dart';
import '../services/api_service.dart';
import 'merchant_detail_screen.dart';
import 'scan_qr_screen.dart';
import '../theme.dart';

class BeneficiosScreen extends StatefulWidget {
  final VoidCallback onBack;

  const BeneficiosScreen({super.key, required this.onBack});

  @override
  State<BeneficiosScreen> createState() => _BeneficiosScreenState();
}

class _BeneficiosScreenState extends State<BeneficiosScreen> {
  static const Color _navyBlue = Color(0xFF003399);
  static const Color _primaryGreen = Color(0xFF008A4B);

  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _featuredBenefitsController = ScrollController();

  bool _isLoading = true;
  bool _showSearch = false;
  String? _error;
  String _searchQuery = '';
  List<Merchant> _merchants = const [];
  Set<String> _favoriteIds = <String>{};
  Set<String> _togglingFavorites = <String>{};
  bool _canScrollFeaturedLeft = false;
  bool _canScrollFeaturedRight = false;

  @override
  void initState() {
    super.initState();
    _featuredBenefitsController.addListener(_syncFeaturedCarouselState);
    fetchBenefits();
  }

  @override
  void dispose() {
    _featuredBenefitsController.removeListener(_syncFeaturedCarouselState);
    _featuredBenefitsController.dispose();
    _searchController.dispose();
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

  bool _isAvailableToday(Merchant merchant) {
    final today = _getCurrentDayName();
    final combinedText = _normalize([
      merchant.name,
      merchant.category,
      ...merchant.benefits.map((b) => '${b.title} ${b.description} ${b.discount}')
    ].join(' '));

    if (combinedText.contains('todos los dias') || combinedText.contains('siempre')) {
      return true;
    }

    // Si no menciona días específicos, asumimos disponible
    final days = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];
    bool mentionsOtherDays = false;
    for (final day in days) {
      if (combinedText.contains(day)) {
        if (day == today) return true;
        mentionsOtherDays = true;
      }
    }

    return !mentionsOtherDays;
  }

  String _getCurrentDayName() {
    final now = DateTime.now();
    switch (now.weekday) {
      case DateTime.monday: return 'lunes';
      case DateTime.tuesday: return 'martes';
      case DateTime.wednesday: return 'miercoles';
      case DateTime.thursday: return 'jueves';
      case DateTime.friday: return 'viernes';
      case DateTime.saturday: return 'sabado';
      case DateTime.sunday: return 'domingo';
      default: return '';
    }
  }

  String _getAvailabilityLabel(Merchant merchant) {
    final combinedText = _normalize([
      merchant.name,
      ...merchant.benefits.map((b) => '${b.title} ${b.description}')
    ].join(' '));
    
    final days = {
      'lunes': 'Lunes',
      'martes': 'Martes',
      'miercoles': 'Miércoles',
      'jueves': 'Jueves',
      'viernes': 'Viernes',
      'sabado': 'Sábados',
      'domingo': 'Domingos',
    };

    List<String> found = [];
    days.forEach((key, value) {
      if (combinedText.contains(key)) found.add(value);
    });

    if (found.isEmpty) return 'Consultar disponibilidad';
    return 'Disponible: ${found.join(", ")}';
  }

  List<Benefit> _visibleBenefits() {
    // Renderizamos todos los comercios recibidos con fallback de beneficio
    // para no ocultar tarjetas cuando un comercio no trae beneficios anidados.
    return _allBenefits();
  }

  Future<void> fetchBenefits({bool showLoader = true}) async {
    if (showLoader) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final merchants = await _apiService.fetchMerchants();
      Set<String> favoriteIds = <String>{};

      try {
        final favorites = await _apiService.fetchFavorites();
        favoriteIds = favorites.map((f) => f.id).toSet();
      } catch (e) {
        // ignore: avoid_print
        print('No se pudieron cargar favoritos: $e');
      }

      if (!mounted) return;
      setState(() {
        _merchants = merchants;
        _favoriteIds = favoriteIds;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _merchants = const [];
        _error = showLoader
            ? _apiService.benefitsError ?? 'No pudimos cargar los comercios.'
            : null;
      });
      if (!showLoader) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo actualizar la lista de beneficios.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _syncFeaturedCarouselState();
        });
      }
    }
  }

  Future<void> _toggleFavorite(Benefit benefit) async {
    final benefitId = benefit.id;
    if (_togglingFavorites.contains(benefitId)) return;

    final wasFavorite = _favoriteIds.contains(benefitId);

    setState(() {
      _togglingFavorites = {..._togglingFavorites, benefitId};
      _favoriteIds = wasFavorite
          ? ({..._favoriteIds}..remove(benefitId))
          : {..._favoriteIds, benefitId};
    });

    try {
      if (wasFavorite) {
        await _apiService.removeFavorite(benefitId);
      } else {
        await _apiService.addFavorite(benefitId);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              wasFavorite ? 'Se quitó de favoritos' : 'Agregado a favoritos'),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _favoriteIds = wasFavorite
            ? {..._favoriteIds, benefitId}
            : ({..._favoriteIds}..remove(benefitId));
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo actualizar favorito. Intenta nuevamente.'),
          duration: Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _togglingFavorites = {..._togglingFavorites}..remove(benefitId);
        });
      }
    }
  }

  void _openBranchScanner() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const ScanQrScreen(),
      ),
    ).then((result) {
      if (result is String && result.startsWith('PH-SUC-')) {
        _handleBranchScan(result);
      }
    });
  }

  void _handleBranchScan(String code) {
    // Simulación: Buscamos un comercio que coincida o simplemente abrimos el detalle de uno
    // En una app real, el backend devolvería el comercio asociado al código de sucursal.
    if (_merchants.isEmpty) return;
    
    final target = _merchants.any((m) => m.id.contains(code.replaceAll('PH-SUC-', ''))) 
      ? _merchants.firstWhere((m) => m.id.contains(code.replaceAll('PH-SUC-', '')))
      : _merchants.first;

    final benefit = target.benefits.isNotEmpty ? target.benefits.first : Benefit(
      id: 'scan-fallback',
      merchantId: target.id,
      merchantName: target.name,
      title: 'Beneficio Sucursal',
      category: target.category,
      description: target.address,
      discount: 'Ver en local',
      status: 'activo',
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MerchantDetailScreen.fromBenefit(
          benefit: benefit,
          benefits: target.benefits.isNotEmpty ? target.benefits : [benefit],
          address: target.address,
          phone: target.phone,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleBenefits = _visibleBenefits();

    return Scaffold(
      backgroundColor: PhColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildGreenHeader(),
            if (_showSearch)
              Container(
                color: _primaryGreen,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar beneficios',
                    filled: true,
                    fillColor: Colors.white,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: _buildContent(visibleBenefits),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGreenHeader() {
    return Container(
      color: _primaryGreen,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
                tooltip: 'Volver',
              ),
              const Expanded(
                child: Text(
                  'Comercios Afiliados',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: _openBranchScanner,
                icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                tooltip: 'Escanear Sucursal',
              ),
              IconButton(
                onPressed: () => setState(() => _showSearch = !_showSearch),
                icon: const Icon(Icons.search, color: Colors.white),
                tooltip: 'Buscar',
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildContent(List<Benefit> visibleBenefits) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: PhColors.blue),
      );
    }

    if (_error != null) {
      return _buildErrorState();
    }

    if (_merchants.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => fetchBenefits(showLoader: false),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 180),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'No hay comercios afiliados disponibles en este momento',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: PhColors.greyText,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final filtered = _filteredMerchants();
    final available = filtered.where(_isAvailableToday).toList();
    final unavailable = filtered.where((m) => !_isAvailableToday(m)).toList();

    return RefreshIndicator(
      onRefresh: () => fetchBenefits(showLoader: false),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          _buildHeroBanner(),
          const SizedBox(height: 18),
          Text(
            'Beneficios destacados',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF111827),
                ),
          ),
          const SizedBox(height: 12),
          _buildFeaturedBenefitsCarousel(visibleBenefits),
          const SizedBox(height: 22),
          if (available.isNotEmpty) ...[
            Text(
              '🟢 Disponibles Hoy',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF008A4B),
                  ),
            ),
            const SizedBox(height: 12),
            ...available.map(_buildMerchantCard),
            const SizedBox(height: 22),
          ],
          if (unavailable.isNotEmpty) ...[
            Text(
              '⚪ No Disponibles Hoy',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF6B7280),
                  ),
            ),
            const SizedBox(height: 12),
            ...unavailable.map((m) => _buildMerchantCard(m, isGrayscale: true)),
          ],
        ],
      ),
    );
  }

  List<Merchant> _filteredMerchants() {
    final query = _normalize(_searchQuery.trim());
    if (query.isEmpty) {
      return _merchants;
    }

    return _merchants.where((merchant) {
      final merchantText = _normalize([
        merchant.name,
        merchant.category,
        merchant.address,
        merchant.phone,
        ...merchant.benefits.map((benefit) => [
              benefit.title,
              benefit.description,
              benefit.discount,
            ].join(' ')),
      ].join(' '));
      return merchantText.contains(query);
    }).toList();
  }

  Widget _buildFeaturedBenefitsCarousel(List<Benefit> visibleBenefits) {
    if (visibleBenefits.isEmpty) {
      return const SizedBox.shrink();
    }

    const cardWidth = 292.0;
    final showArrows = visibleBenefits.length > 1;

    return SizedBox(
      height: 250,
      child: Stack(
        children: [
          ListView.builder(
            controller: _featuredBenefitsController,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.only(
              left: 0,
              right: showArrows && _canScrollFeaturedRight ? 48 : 0,
            ),
            itemCount: visibleBenefits.length,
            itemBuilder: (context, index) {
              final benefit = visibleBenefits[index];
              final isLast = index == visibleBenefits.length - 1;

              return Padding(
                padding: EdgeInsets.only(right: isLast ? 0 : 12),
                child: SizedBox(
                  width: cardWidth,
                  child: _buildBenefitCard(benefit),
                ),
              );
            },
          ),
          if (showArrows && _canScrollFeaturedLeft)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: false,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: _buildFeaturedArrowButton(
                      key: const ValueKey('featured-left-arrow'),
                      icon: Icons.chevron_left,
                      onPressed: () => _scrollFeaturedBenefits(-1),
                    ),
                  ),
                ),
              ),
            ),
          if (showArrows && _canScrollFeaturedRight)
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: _buildFeaturedArrowButton(
                    key: const ValueKey('featured-right-arrow'),
                    icon: Icons.chevron_right,
                    onPressed: () => _scrollFeaturedBenefits(1),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFeaturedArrowButton({
    required Key key,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Material(
      key: key,
      color: Colors.white,
      elevation: 1,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Icon(icon, color: const Color(0xFF111827), size: 24),
        ),
      ),
    );
  }

  void _scrollFeaturedBenefits(int direction) {
    if (!_featuredBenefitsController.hasClients) return;

    const step = 304.0;
    final position = _featuredBenefitsController.position;
    final target = (position.pixels + (step * direction)).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    _featuredBenefitsController.animateTo(
      target.toDouble(),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _syncFeaturedCarouselState() {
    if (!_featuredBenefitsController.hasClients || !mounted) return;

    final position = _featuredBenefitsController.position;
    final nextCanScrollLeft = position.pixels > position.minScrollExtent + 1;
    final nextCanScrollRight = position.pixels < position.maxScrollExtent - 1;

    if (nextCanScrollLeft == _canScrollFeaturedLeft &&
        nextCanScrollRight == _canScrollFeaturedRight) {
      return;
    }

    setState(() {
      _canScrollFeaturedLeft = nextCanScrollLeft;
      _canScrollFeaturedRight = nextCanScrollRight;
    });
  }

  Widget _buildHeroBanner() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFDBE8FB),
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'BENEFICIOS',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: _navyBlue,
              height: 1,
            ),
          ),
          const Text(
            'Padre Hurtado',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _navyBlue,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Accede a todos los beneficios de salud que tenemos para ti.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF374151),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryGreen,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Ver beneficios',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFFDECEC),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.priority_high_rounded,
                  color: Color(0xFFE53E3E),
                  size: 34,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No pudimos cargar los comercios.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF374151),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: fetchBenefits,
              style: ElevatedButton.styleFrom(
                backgroundColor: _navyBlue,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Reintentar',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitCard(Benefit benefit) {
    final merchantName = benefit.merchantName.trim().isEmpty
        ? benefit.title.trim()
        : benefit.merchantName.trim();
    
    // Buscar el comercio correspondiente para obtener el logoUrl
    final merchant = _merchantForBenefit(benefit);
    final logoUrl = merchant?.logoUrl ?? '';

    final title =
        benefit.title.trim().isEmpty ? merchantName : benefit.title.trim();
    final description = benefit.description.trim().isEmpty
        ? 'Sin descripcion adicional.'
        : benefit.description.trim();
    final isFavorite = _favoriteIds.contains(benefit.id);
    final isToggling = _togglingFavorites.contains(benefit.id);
    final iconData = _iconForBenefit(benefit, merchantName);
    final validText = benefit.fechaFin?.trim().isNotEmpty == true
        ? 'Vigencia: ${benefit.fechaFin!.trim()}'
        : 'Condiciones en detalle';
    final discount = _formatDiscountBadge(benefit.discount);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          final merchantBenefits = _benefitsForMerchant(benefit);
          final merchant = _merchantForBenefit(benefit);
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MerchantDetailScreen.fromBenefit(
                benefit: benefit,
                benefits: merchantBenefits,
                isFavorite: isFavorite,
                address: merchant?.address,
                phone: merchant?.phone,
                latitude: merchant?.latitude,
                longitude: merchant?.longitude,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF0F1F3)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x11000000),
                blurRadius: 14,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F4EE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: logoUrl.isNotEmpty
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                logoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Icon(
                                  _iconForBenefit(benefit, merchantName),
                                  color: _primaryGreen,
                                  size: 22,
                                ),
                              ),
                            )
                          : Icon(iconData, color: _primaryGreen, size: 22),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        merchantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed:
                          isToggling ? null : () => _toggleFavorite(benefit),
                      tooltip: isFavorite
                          ? 'Quitar de favoritos'
                          : 'Agregar a favoritos',
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 24, minHeight: 24),
                      icon: isToggling
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              isFavorite
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              color: const Color(0xFFE53E3E),
                              size: 22,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF111827),
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF667085),
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0F9D58),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        discount,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        validText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: PhColors.greyText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMerchantCard(Merchant merchant, {bool isGrayscale = false}) {
    final benefits = merchant.benefits;
    final primaryBenefit = benefits.isNotEmpty ? benefits.first : null;
    final secondaryCount = benefits.length > 1 ? benefits.length - 1 : 0;
    final merchantName = merchant.name.trim().isEmpty ? 'Sin nombre' : merchant.name.trim();
    final category = merchant.category.trim().isEmpty ? 'General' : merchant.category.trim();
    final address = merchant.address.trim().isEmpty ? 'Sin direccion' : merchant.address.trim();
    final logoUrl = merchant.logoUrl.trim();
    final iconData = primaryBenefit != null
        ? _iconForBenefit(primaryBenefit, merchantName)
        : Icons.storefront_outlined;

    Widget cardContent = Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0F1F3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x11000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F4EE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: logoUrl.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            logoUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              iconData,
                              color: _primaryGreen,
                              size: 22,
                            ),
                          ),
                        )
                      : Icon(iconData, color: _primaryGreen, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        merchantName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isGrayscale ? const Color(0xFF9CA3AF) : const Color(0xFF0F9D58),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    benefits.length == 1
                        ? '1 beneficio'
                        : '${benefits.length} beneficios',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              primaryBenefit?.title.trim().isNotEmpty == true
                  ? primaryBenefit!.title.trim()
                  : 'Beneficio destacado',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isGrayscale ? _getAvailabilityLabel(merchant) : (primaryBenefit?.description.trim().isNotEmpty == true
                  ? primaryBenefit!.description.trim()
                  : address),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: isGrayscale ? const Color(0xFFE53E3E) : const Color(0xFF667085),
                fontWeight: isGrayscale ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            if (secondaryCount > 0) ...[
              const SizedBox(height: 10),
              Text(
                secondaryCount == 1
                    ? 'y 1 beneficio más disponible'
                    : 'y $secondaryCount beneficios más disponibles',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isGrayscale ? const Color(0xFF9CA3AF) : const Color(0xFF0B6E4F),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (isGrayscale) {
      cardContent = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0.2126, 0.7152, 0.0722, 0, 0,
          0,      0,      0,      1, 0,
        ]),
        child: cardContent,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isGrayscale ? null : () {
            final initialBenefit = primaryBenefit ?? Benefit(
              id: 'merchant-${merchant.id}-fallback',
              merchantId: merchant.id,
              merchantName: merchantName,
              title: 'Beneficio sin título',
              category: merchant.category,
              description: address,
              discount: 'Ver en local',
              status: 'activo',
            );

            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MerchantDetailScreen.fromBenefit(
                  benefit: initialBenefit,
                  benefits: benefits.isNotEmpty ? benefits : [initialBenefit],
                  isFavorite: _favoriteIds.contains(initialBenefit.id),
                  address: merchant.address,
                  phone: merchant.phone,
                  latitude: merchant.latitude,
                  longitude: merchant.longitude,
                ),
              ),
            );
          },
          borderRadius: BorderRadius.circular(18),
          child: cardContent,
        ),
      ),
    );
  }

  IconData _iconForBenefit(Benefit benefit, String merchantName) {
    final keyword =
        _normalize('${benefit.category} $merchantName ${benefit.title}');
    if (keyword.contains('pizza') ||
        keyword.contains('pizzeria') ||
        keyword.contains('gastr')) {
      return Icons.local_pizza_outlined;
    }
    if (keyword.contains('farmacia') ||
        keyword.contains('salud') ||
        keyword.contains('medic')) {
      return Icons.local_hospital_outlined;
    }
    if (keyword.contains('gim') ||
        keyword.contains('fit') ||
        keyword.contains('deporte')) {
      return Icons.fitness_center_outlined;
    }
    if (keyword.contains('libreria') ||
        keyword.contains('libro') ||
        keyword.contains('educa')) {
      return Icons.menu_book_outlined;
    }
    return Icons.storefront_outlined;
  }

  List<Benefit> _benefitsForMerchant(Benefit selected) {
    final source = _allBenefits();
    final selectedMerchantId = selected.merchantId.trim();
    final selectedMerchantName = _normalize(selected.merchantName.trim().isEmpty
        ? selected.title
        : selected.merchantName);

    final matches = source.where((benefit) {
      final benefitMerchantId = benefit.merchantId.trim();
      if (selectedMerchantId.isNotEmpty && benefitMerchantId.isNotEmpty) {
        return benefitMerchantId == selectedMerchantId;
      }
      final benefitMerchantName = _normalize(
        benefit.merchantName.trim().isEmpty
            ? benefit.title
            : benefit.merchantName,
      );
      return benefitMerchantName == selectedMerchantName;
    }).toList();

    if (matches.isEmpty) {
      return [selected];
    }
    return matches;
  }

  List<Benefit> _allBenefits() {
    final collected = <Benefit>[];
    for (final merchant in _merchants) {
      if (merchant.benefits.isNotEmpty) {
        collected.addAll(merchant.benefits);
        continue;
      }

      final merchantName =
          merchant.name.trim().isEmpty ? 'Sin nombre' : merchant.name.trim();
      final fallbackDescription = merchant.address.trim().isEmpty
          ? 'Sin direccion'
          : merchant.address.trim();

      collected.add(
        Benefit(
          id: 'merchant-${merchant.id}-fallback',
          merchantId: merchant.id,
          merchantName: merchantName,
          title: 'Beneficio sin título',
          category: merchant.category,
          description: fallbackDescription,
          discount: 'Ver en local',
          status: 'activo',
        ),
      );
    }
    return collected;
  }

  Merchant? _merchantForBenefit(Benefit selected) {
    final selectedMerchantId = selected.merchantId.trim();
    final selectedMerchantName = _normalize(
      selected.merchantName.trim().isEmpty ? selected.title : selected.merchantName,
    );

    for (final merchant in _merchants) {
      if (selectedMerchantId.isNotEmpty && merchant.id.trim() == selectedMerchantId) {
        return merchant;
      }

      if (selectedMerchantId.isEmpty &&
          _normalize(merchant.name.trim()) == selectedMerchantName) {
        return merchant;
      }
    }

    return null;
  }

  String _formatDiscountBadge(String rawDiscount) {
    final value = rawDiscount.trim();
    if (value.isEmpty) return '0% DCTO';

    final match = RegExp(r'(\d+(?:[\.,]\d+)?)').firstMatch(value);
    if (match == null) {
      return value.toUpperCase().contains('DCTO')
          ? value.toUpperCase()
          : '${value.toUpperCase()} DCTO';
    }

    final numeric = match.group(1)!.replaceAll(',', '.');
    final parsed = double.tryParse(numeric);
    if (parsed == null) return '$numeric% DCTO';

    final cleaned =
        parsed % 1 == 0 ? parsed.toInt().toString() : parsed.toStringAsFixed(1);
    return '$cleaned% DCTO';
  }
}
