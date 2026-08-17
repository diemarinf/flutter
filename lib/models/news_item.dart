class NewsItem {
  final String id;
  final String title;
  final String body;
  final String imagePath;
  final String summary;
  final String publishedAt;

  const NewsItem({
    required this.id,
    required this.title,
    required this.body,
    required this.imagePath,
    required this.summary,
    required this.publishedAt,
  });

  factory NewsItem.fromJson(Map<String, dynamic> json) {
    String firstString(List<dynamic> values, {String fallback = ''}) {
      for (final value in values) {
        if (value == null) continue;
        final text = value.toString().trim();
        if (text.isNotEmpty) return text;
      }
      return fallback;
    }

    String normalizeImagePath(String raw) {
      if (raw.startsWith('assets/')) return raw;
      if (raw.startsWith('/images/')) {
        return 'assets/images/${raw.split('/').last}';
      }
      return raw.isEmpty ? 'assets/images/news-plaza.png' : raw;
    }

    return NewsItem(
      id: firstString([json['id'], json['news_id']], fallback: 'news_local'),
      title: firstString([json['title'], json['titulo']], fallback: 'Sin titular'),
      body: firstString([json['body'], json['description'], json['descripcion']], fallback: ''),
      imagePath: normalizeImagePath(
        firstString([json['image'], json['img'], json['image_url']], fallback: 'assets/images/news-plaza.png'),
      ),
      summary: firstString([
        json['summary'],
        json['excerpt'],
        json['bajada'],
        json['description'],
        json['descripcion'],
      ]),
      publishedAt: firstString([
        json['published_at'],
        json['date'],
        json['fecha'],
        json['created_at'],
      ], fallback: '2026-08-07'),
    );
  }

  static const NewsItem fallbackLatest = NewsItem(
    id: 'news_alumbrado',
    title: 'MEJORAS EN ILUMINACION PARA NUESTRA COMUNA',
    body:
        'La Municipalidad de Padre Hurtado inició la renovación del alumbrado público en más de 20 calles, instalando luminarias LED de bajo consumo para mejorar la seguridad y reducir el gasto energético de la comuna.',
    imagePath: 'assets/images/news-plaza.png',
    summary: 'Mejoras en iluminación para reforzar seguridad y eficiencia energética en la comuna.',
    publishedAt: '2026-08-07',
  );

  static const List<NewsItem> fallbackItems = [
    NewsItem(
      id: 'news_alumbrado',
      title: 'MEJORAS EN ILUMINACION PARA NUESTRA COMUNA',
      body:
          'La Municipalidad de Padre Hurtado inició la renovación del alumbrado público en más de 20 calles, instalando luminarias LED de bajo consumo para mejorar la seguridad y reducir el gasto energético de la comuna.',
      imagePath: 'assets/images/news-plaza.png',
      summary: 'Mejoras en iluminación para reforzar seguridad y eficiencia energética en la comuna.',
      publishedAt: '2026-08-07',
    ),
    NewsItem(
      id: 'news_plaza',
      title: 'NUEVA PLAZA ACTIVA PARA VILLA LOS NARANJOS',
      body:
          'Se inauguró una nueva plaza con máquinas de ejercicio, juegos infantiles y áreas verdes para el disfrute de las familias del sector.',
      imagePath: 'assets/images/event-feria.png',
      summary: 'Nuevo espacio recreativo con áreas verdes y equipamiento deportivo comunitario.',
      publishedAt: '2026-08-05',
    ),
    NewsItem(
      id: 'news_reciclaje',
      title: 'CAMPANA DE RECICLAJE TODO EL MES',
      body:
          'Habrá puntos limpios móviles en distintos barrios para fomentar el reciclaje de vidrio, papel y plástico. Revisa el calendario por sector en las redes municipales.',
      imagePath: 'assets/images/event-reciclaje.png',
      summary: 'Puntos limpios móviles y calendario barrial durante todo el mes.',
      publishedAt: '2026-08-03',
    ),
  ];
}