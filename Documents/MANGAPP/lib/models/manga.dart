class Manga {
  final String id;
  final String title;
  final Map<String, String> localizedSynopsis;
  final String coverUrl;
  final String status;
  final int? year;
  final String? demographic;
  final String? author;
  final List<String> tags;
  final List<String> availableTranslatedLanguages;

  Manga({
    required this.id, 
    required this.title, 
    required this.localizedSynopsis, 
    required this.coverUrl,
    this.status = 'unknown',
    this.year,
    this.demographic,
    this.author,
    this.tags = const [],
    this.availableTranslatedLanguages = const [],
  });

  String get proxiedCoverUrl {
    return coverUrl;
  }
  
  String getSynopsis(String lang) {
    if (localizedSynopsis.containsKey(lang) && localizedSynopsis[lang]!.isNotEmpty) {
      return localizedSynopsis[lang]!;
    }
    if (localizedSynopsis.containsKey('en') && localizedSynopsis['en']!.isNotEmpty) {
      return localizedSynopsis['en']!;
    }
    if (localizedSynopsis.values.isNotEmpty) {
      return localizedSynopsis.values.first;
    }
    return ''; // Vazio sinalizará necessidade de tradução mecânica
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'synopsis': localizedSynopsis, 
      'coverUrl': coverUrl,
      'status': status,
      'year': year,
      'demographic': demographic,
      'author': author,
      'tags': tags,
      'availableTranslatedLanguages': availableTranslatedLanguages,
    };
  }

  factory Manga.fromJson(Map<String, dynamic> json) {
    final mapSyn = <String, String>{};

    // Check if it's our internal JSON (from SharedPreferences)
    if (json.containsKey('coverUrl') && !json.containsKey('attributes')) {
      final oldSyn = json['synopsis'];
      if (oldSyn is String) {
         mapSyn['fallback'] = oldSyn;
      } else if (oldSyn is Map) {
         oldSyn.forEach((k, v) => mapSyn[k.toString()] = v.toString());
      }
      return Manga(
        id: json['id'] ?? '',
        title: json['title'] ?? '',
        localizedSynopsis: mapSyn,
        coverUrl: json['coverUrl'] ?? '',
        status: json['status'] ?? 'unknown',
        year: json['year'],
        demographic: json['demographic'],
        author: json['author'],
        tags: List<String>.from(json['tags'] ?? []),
        availableTranslatedLanguages: List<String>.from(json['availableTranslatedLanguages'] ?? []),
      );
    }
    
    // MangaDex API Payload
    final attrs = json['attributes'] ?? {};
    final titleObj = attrs['title'] ?? {};
    
    String title = 'Unknown';
    if (titleObj.isNotEmpty) {
       title = titleObj['en'] ?? titleObj.values.first;
    }

    final descObj = attrs['description'];
    if (descObj is Map) {
       descObj.forEach((k, v) => mapSyn[k.toString()] = v.toString());
    }

    String coverFileName = '';
    String authorName = '';
    final rels = json['relationships'] as List? ?? [];
    for (var rel in rels) {
      if (rel['type'] == 'cover_art') {
        coverFileName = rel['attributes']?['fileName'] ?? '';
      }
      if (rel['type'] == 'author') {
        final authAttrs = rel['attributes'];
        if (authAttrs != null && authAttrs['name'] != null) {
           authorName = authAttrs['name'];
        }
      }
    }

    final id = json['id'] ?? '';
    final coverUrl = coverFileName.isNotEmpty 
        ? 'https://uploads.mangadex.org/covers/$id/$coverFileName.512.jpg' 
        : '';

    // Extração de Metadados Claros
    final status = attrs['status'] ?? 'unknown';
    final year = attrs['year']; // pode ser int ou nulo
    final demographic = attrs['publicationDemographic'];
    
    // Tags
    final tagsList = attrs['tags'] as List? ?? [];
    final tags = <String>[];
    for (var tg in tagsList) {
      final tNameObj = tg['attributes']?['name'] ?? {};
      if (tNameObj.isNotEmpty) {
        tags.add(tNameObj.values.first.toString());
      }
    }

    // Languages
    final langsList = attrs['availableTranslatedLanguages'] as List? ?? [];
    final langs = langsList.where((l) => l != null).map((l) => l.toString()).toList();

    return Manga(
      id: id,
      title: title,
      localizedSynopsis: mapSyn,
      coverUrl: coverUrl,
      status: status,
      year: year is int ? year : int.tryParse(year?.toString() ?? ''),
      demographic: demographic,
      author: authorName.isNotEmpty ? authorName : null,
      tags: tags,
      availableTranslatedLanguages: langs,
    );
  }
}
