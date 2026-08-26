class RedemptionHistoryItem {
  final String id;
  final String merchantName;
  final String benefitTitle;
  final String redeemedAt;

  const RedemptionHistoryItem({
    required this.id,
    required this.merchantName,
    required this.benefitTitle,
    required this.redeemedAt,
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
      ], fallback: 'sin-id'),
      merchantName: firstString([
        json['comercio'],
      ], fallback: 'Comercio'),
      benefitTitle: firstString([
        json['beneficio'],
      ], fallback: 'Beneficio canjeado'),
      redeemedAt: firstString([
        json['redeemed_at'],
      ]),
    );
  }
}