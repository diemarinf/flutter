class NotificationItem {
  final String id;
  final String title;
  final String body;
  final bool read;
  final String createdAt;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    String firstString(List<dynamic> values, {String fallback = ''}) {
      for (final v in values) {
        if (v == null) continue;
        final asText = v.toString().trim();
        if (asText.isNotEmpty) return asText;
      }
      return fallback;
    }

    bool asBool(dynamic value) {
      if (value is bool) return value;
      if (value is num) return value != 0;
      if (value is String) {
        final normalized = value.toLowerCase().trim();
        return normalized == '1' || normalized == 'true' || normalized == 'yes';
      }
      return false;
    }

    return NotificationItem(
      id: firstString([json['id'], json['notification_id']], fallback: '0'),
      title: firstString([json['title'], json['titulo']], fallback: 'Notificacion'),
      body: firstString([json['body'], json['message'], json['mensaje']]),
      read: asBool(json['read'] ?? json['is_read']),
      createdAt: firstString([json['created_at'], json['createdAt']]),
    );
  }

  NotificationItem copyWith({
    String? id,
    String? title,
    String? body,
    bool? read,
    String? createdAt,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      read: read ?? this.read,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
