class Anime {
  const Anime({
    required this.id,
    required this.title,
    required this.cover,
    this.banner = '',
    this.description = '',
    this.score = 0,
    this.year = '',
    this.episodes = 0,
    this.genres = const [],
    this.status = '',
    this.animeGoUrl = '',
    this.altTitles = const [],
  });

  final int id;
  final String title;
  final String cover;
  final String banner;
  final String description;
  final double score;
  final String year;
  final int episodes;
  final List<String> genres;
  final String status;
  final String animeGoUrl;
  final List<String> altTitles;

  factory Anime.fromAniList(Map<String, dynamic> json) {
    final title = json['title'] as Map<String, dynamic>? ?? {};
    final images = json['coverImage'] as Map<String, dynamic>? ?? {};
    final seasonYear = json['seasonYear']?.toString() ?? '';
    return Anime(
      id: json['id'] as int? ?? 0,
      title: (title['userPreferred'] ?? title['english'] ?? title['romaji'] ?? 'Без названия').toString(),
      cover: (images['extraLarge'] ?? images['large'] ?? '').toString(),
      banner: (json['bannerImage'] ?? '').toString(),
      description: (json['description'] ?? '').toString().replaceAll(RegExp(r'<[^>]*>'), ''),
      score: ((json['averageScore'] ?? 0) as num).toDouble() / 10,
      year: seasonYear,
      episodes: json['episodes'] as int? ?? 0,
      genres: (json['genres'] as List? ?? []).map((e) => e.toString()).toList(),
      status: (json['status'] ?? '').toString(),
      altTitles: [title['romaji'], title['english']].whereType<String>().toList(),
    );
  }
}
