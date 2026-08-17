class RedemptionHistoryItem {
  final String id;
  final String merchantName;
  final String benefitTitle;
  final String redeemedAt;
  final String status;
  final String qrToken;

  const RedemptionHistoryItem({
    required this.id,
    required this.merchantName,
    required this.benefitTitle,
    required this.redeemedAt,
    required this.status,
    required this.qrToken,
  });

  factory RedemptionHistoryItem.fromJson(Map<String, dynamic> json) {
    String firstString(List<dynamic> values, {String fallback = ''}) {
      for (final value in values) {
        if (value == null) continue;
        final text = value.toString().trim();
        if (text.isNotEmpty) return text;
      }
      return fallback;
    }

    return RedemptionHistoryItem(
      id: firstString([
        json['id'],
        json['redeem_id'],
        json['redemption_id'],
      ], fallback: 'sin-id'),
      merchantName: firstString([
        json['merchant_name'],
        json['merchantName'],
        json['merchant'],
        json['comercio_nombre'],
      ], fallback: 'Comercio'),
      benefitTitle: firstString([
        json['benefit_title'],
        json['benefitTitle'],
        json['benefit_name'],
        json['title'],
        json['beneficio_nombre'],
      ], fallback: 'Beneficio canjeado'),
      redeemedAt: firstString([
        json['redeemed_at'],
        json['redeemedAt'],
        json['created_at'],
        json['date'],
      ]),
      status: firstString([
        json['status'],
        json['estado'],
      ], fallback: 'canjeado'),
      qrToken: firstString([
        json['qr_token'],
        json['qrToken'],
      ]),
    );
  }
}