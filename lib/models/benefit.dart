class Benefit {
  final String id;
  final String merchantId;
  final String merchantName;
  final String title;
  final String category;
  final String description;
  final String discount;
  final String status;
  final String? fechaFin;
  final String? icon; // Optional, can map from category
  final String? color; // Optional

  Benefit({
    required this.id,
    required this.merchantId,
    required this.merchantName,
    required this.title,
    required this.category,
    required this.description,
    required this.discount,
    required this.status,
    this.fechaFin,
    this.icon,
    this.color,
  });

  factory Benefit.fromJson(Map<String, dynamic> json) {
    String firstString(List<dynamic> values, {String fallback = ''}) {
      for (final v in values) {
        if (v == null) continue;
        final asText = v.toString().trim();
        if (asText.isNotEmpty) return asText;
      }
      return fallback;
    }

    return Benefit(
      id: firstString([json['id'], json['benefit_id'], json['uuid']],
          fallback: 'sin-id'),
      merchantId: firstString([json['merchant_id'], json['comercio_id']]),
      merchantName: firstString([
        json['merchant_name'],
        json['merchantName'],
        json['merchant'],
        json['proveedor'],
        json['provider'],
      ]),
      title: firstString([
        json['titulo'],
        json['title'],
        json['nombre'],
      ], fallback: 'Beneficio sin título'),
      category: firstString([
        json['categoria'],
        json['category'],
        json['rubro'],
      ], fallback: 'General'),
      description: firstString([
        json['descripcion'],
        json['description'],
        json['detalle'],
      ]),
      discount: firstString([
        json['descuento'],
        json['discount'],
        json['rebaja'],
      ]),
      status: firstString([
        json['status'],
        json['estado'],
      ], fallback: 'pending'),
      fechaFin: (() {
        final value = firstString([
          json['expiration_date'],
          json['expirationDate'],
          json['fecha_expiracion'],
          json['fecha_fin'],
          json['expires_at'],
          json['valid_until'],
        ]);
        return value.isEmpty ? null : value;
      })(),
      icon: json['icon']?.toString(),
      color: json['color']?.toString(),
    );
  }
}
