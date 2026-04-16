class Chapter {
  final String id;
  final String title;
  final String chapterNumber;
  final String language;

  Chapter({
    required this.id,
    required this.title,
    required this.chapterNumber,
    required this.language,
  });

  factory Chapter.fromJson(Map<String, dynamic> json) {
    final attributes = json['attributes'] ?? {};
    return Chapter(
      id: json['id'] ?? '',
      title: attributes['title'] ?? '',
      chapterNumber: attributes['chapter'] ?? '',
      language: attributes['translatedLanguage'] ?? 'en',
    );
  }
}
