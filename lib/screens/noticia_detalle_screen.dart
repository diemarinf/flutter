import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/news_item.dart';
import '../theme.dart';

class NoticiaDetalleScreen extends StatelessWidget {
  const NoticiaDetalleScreen({
    super.key,
    required this.news,
    required this.onBack,
  });

  final NewsItem news;
  final VoidCallback onBack;

  String _formatDate(String raw) {
    try {
      final parsed = DateTime.parse(raw);
      return DateFormat('dd/MM/yyyy').format(parsed);
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PhColors.bg,
      appBar: AppBar(
        leading: IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Volver',
        ),
        title: const Text(
          'Noticia',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: PhColors.blue,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              news.imagePath,
              height: 220,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 220,
                color: Colors.grey.shade300,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _formatDate(news.publishedAt),
            style: const TextStyle(
              color: PhColors.green,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            news.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF111827),
              height: 1.15,
            ),
          ),
          if (news.summary.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              news.summary,
              style: const TextStyle(
                fontSize: 15,
                color: Color(0xFF4B5563),
                height: 1.45,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            news.body,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xFF374151),
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}
