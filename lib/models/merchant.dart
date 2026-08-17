import 'benefit.dart';

class Merchant {
  final String id;
  final String name;
  final String category;
  final String address;
  final String schedule;
  final String phone;
  final String emailContact;
  final String imageUrl;
  final String logoUrl;
  final double? rating;
  final int? reviewCount;
  final double? latitude;
  final double? longitude;
  final List<Benefit> benefits;

  const Merchant({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.schedule,
    required this.phone,
    required this.emailContact,
    required this.imageUrl,
    required this.logoUrl,
    required this.rating,
    required this.reviewCount,
    required this.latitude,
    required this.longitude,
    required this.benefits,
  });

  factory Merchant.fromJson(Map<String, dynamic> json) {
    String firstString(List<dynamic> values, {String fallback = ''}) {
      for (final value in values) {
        if (value == null) continue;
        final asText = value.toString().trim();
        if (asText.isNotEmpty) return asText;
      }
      return fallback;
    }

    double? firstDouble(List<dynamic> values) {
      for (final value in values) {
        if (value == null) continue;
        if (value is num) return value.toDouble();
        final parsed = double.tryParse(value.toString());
        if (parsed != null) return parsed;
      }
      return null;
    }

    int? firstInt(List<dynamic> values) {
      for (final value in values) {
        if (value == null) continue;
        if (value is int) return value;
        if (value is num) return value.toInt();
        final parsed = int.tryParse(value.toString());
        if (parsed != null) return parsed;
      }
      return null;
    }

    List<dynamic> extractBenefitsList() {
      final nested = [
        json['benefits'],
        json['offers'],
        json['promotions'],
        json['items'],
        if (json['data'] is Map<String, dynamic>)
          ...(json['data'] as Map<String, dynamic>).values,
      ];

      for (final candidate in nested) {
        if (candidate is List) return candidate;
      }
      return const [];
    }

    final merchantId = firstString(
      [json['id'], json['merchant_id'], json['comercio_id'], json['uuid']],
      fallback: 'sin-id',
    );

    final merchantName = firstString([
      json['nombre_fantasia'],
      json['name'],
      json['merchant_name'],
      json['nombre'],
      json['title'],
    ], fallback: 'Sin nombre');

    final merchantCategory = firstString([
      json['rubro'],
      json['category'],
      json['categoria'],
    ], fallback: 'Sin categoria');

    final mappedBenefits = extractBenefitsList().whereType<Map>().map((item) {
      final benefitJson = Map<String, dynamic>.from(item);
      if (!benefitJson.containsKey('merchant_id') ||
          (benefitJson['merchant_id']?.toString().trim().isEmpty ?? true)) {
        benefitJson['merchant_id'] = merchantId;
      }
      if (!benefitJson.containsKey('merchant_name') ||
          (benefitJson['merchant_name']?.toString().trim().isEmpty ?? true)) {
        benefitJson['merchant_name'] = merchantName;
      }
      return Benefit.fromJson(benefitJson);
    }).toList();

    return Merchant(
      id: merchantId,
      name: merchantName,
      category: merchantCategory,
      address: firstString([
        json['direccion'],
        json['address'],
        json['location'],
      ], fallback: 'Sin direccion'),
      schedule: firstString(
          [json['schedule'], json['horario'], json['opening_hours']]),
      phone:
          firstString([json['phone'], json['telefono'], json['contact_phone']]),
      emailContact: firstString([
        json['email_contacto'],
        json['email_contact'],
        json['contact_email'],
        json['email'],
      ]),
      imageUrl:
          firstString([json['image_url'], json['image'], json['cover_image']]),
      logoUrl: firstString([json['logo_url'], json['logo'], json['avatar']]),
      rating: firstDouble([json['rating'], json['score']]),
      reviewCount:
          firstInt([json['review_count'], json['reviews'], json['votes']]),
      latitude: firstDouble([json['latitude'], json['lat'], json['coord_lat']]),
      longitude:
          firstDouble([json['longitude'], json['lng'], json['coord_lng']]),
      benefits: mappedBenefits,
    );
  }
}
