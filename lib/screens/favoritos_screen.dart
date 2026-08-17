import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/benefit.dart';
import '../services/api_service.dart';
import '../theme.dart';

class FavoritosScreen extends StatefulWidget {
  final VoidCallback onBack;

  const FavoritosScreen({super.key, required this.onBack});

  @override
  State<FavoritosScreen> createState() => _FavoritosScreenState();
}

class _FavoritosScreenState extends State<FavoritosScreen> {
  final ApiService _apiService = ApiService();

  bool _isLoading = true;
  Set<String> _removingIds = <String>{};
  String? _error;
  List<Benefit> _favorites = const [];

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final favorites = await _apiService.fetchFavorites();
      if (!mounted) return;

      setState(() {
        _favorites = favorites;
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

  String _formatFecha(String fechaIso) {
    try {
      final parsed = DateTime.parse(fechaIso);
      return DateFormat('dd/MM/yyyy').format(parsed);
    } catch (_) {
      return fechaIso;
    }
  }

  Future<void> _removeFavorite(Benefit benefit) async {
    final benefitId = benefit.id;
    if (_removingIds.contains(benefitId)) return;

    setState(() {
      _removingIds = {..._removingIds, benefitId};
      _favorites = _favorites.where((f) => f.id != benefitId).toList();
    });

    try {
      await _apiService.removeFavorite(benefitId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Favorito eliminado')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _favorites = [benefit, ..._favorites];
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo eliminar favorito.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _removingIds = {..._removingIds}..remove(benefitId);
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
          'Favoritos',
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
                onPressed: _loadFavorites,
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

    if (_favorites.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Aun no tienes beneficios favoritos.',
            textAlign: TextAlign.center,
            style: TextStyle(color: PhColors.greyText),
          ),
        ),
      );
    }

    final groupedFavorites = _groupFavoritesByMerchant();

    return RefreshIndicator(
      onRefresh: _loadFavorites,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: groupedFavorites.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _buildMerchantFavoriteCard(groupedFavorites[index]),
      ),
    );
  }

  List<_FavoriteMerchantGroup> _groupFavoritesByMerchant() {
    final groups = <String, _FavoriteMerchantGroup>{};

    for (final favorite in _favorites) {
      final key = favorite.merchantId.trim().isNotEmpty
          ? favorite.merchantId.trim()
          : favorite.merchantName.trim().isNotEmpty
              ? favorite.merchantName.trim().toLowerCase()
              : 'sin-comercio';

      groups.putIfAbsent(
        key,
        () => _FavoriteMerchantGroup(
          merchantId: key,
          merchantName: favorite.merchantName.trim().isEmpty
              ? 'Comercio no informado'
              : favorite.merchantName.trim(),
          category: favorite.category.trim().isEmpty ? 'General' : favorite.category.trim(),
        ),
      ).benefits.add(favorite);
    }

    return groups.values.toList();
  }

  Widget _buildMerchantFavoriteCard(_FavoriteMerchantGroup group) {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    group.merchantName,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: PhColors.blue,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${group.benefits.length} beneficios',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: PhColors.green,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Categoria: ${group.category}',
              style: const TextStyle(fontSize: 13, color: PhColors.greyText),
            ),
            const SizedBox(height: 12),
            ...group.benefits.map((benefit) {
              final isRemoving = _removingIds.contains(benefit.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              benefit.title.trim().isEmpty
                                  ? 'Beneficio sin título'
                                  : benefit.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: isRemoving ? null : () => _removeFavorite(benefit),
                            icon: isRemoving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.favorite, color: PhColors.red),
                          ),
                        ],
                      ),
                      if (benefit.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          benefit.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: PhColors.greyText,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        benefit.discount.isEmpty
                            ? 'Descuento por confirmar'
                            : benefit.discount,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: PhColors.green,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Estado: ${benefit.status}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: PhColors.greyText,
                        ),
                      ),
                      if (benefit.fechaFin != null && benefit.fechaFin!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Valido hasta: ${_formatFecha(benefit.fechaFin!)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: PhColors.greyText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
            if (group.benefits.length == 1)
              const Text(
                '1 beneficio favorito en este comercio',
                style: TextStyle(fontSize: 12, color: PhColors.greyText),
              ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteMerchantGroup {
  _FavoriteMerchantGroup({
    required this.merchantId,
    required this.merchantName,
    required this.category,
  });

  final String merchantId;
  final String merchantName;
  final String category;
  final List<Benefit> benefits = [];
}
