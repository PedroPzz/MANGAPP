import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/manga.dart';
import '../models/chapter.dart';

class ApiService {
  static const String mangadexBaseUrl = 'https://api.mangadex.org';

  // Top Mangas
  Future<List<Manga>> getTopMangas({String lang = 'all'}) async {
    Map<String, dynamic> queryParams = {
      'limit': '20',
      'order[followedCount]': 'desc',
      'includes[]': 'cover_art',
    };
    if (lang != 'all') {
      queryParams['availableTranslatedLanguage[]'] = lang;
    }

    final uri = Uri.parse('$mangadexBaseUrl/manga').replace(queryParameters: queryParams);
    
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((m) => Manga.fromJson(m)).toList();
    }
    throw Exception('Failed to load top mangas');
  }

  // Recent Mangas
  Future<List<Manga>> getRecentMangas({String lang = 'all'}) async {
    Map<String, dynamic> queryParams = {
      'limit': '20',
      'order[latestUploadedChapter]': 'desc',
      'includes[]': 'cover_art',
      'hasAvailableChapters': 'true',
    };
    if (lang != 'all') {
      queryParams['availableTranslatedLanguage[]'] = lang;
    }

    final uri = Uri.parse('$mangadexBaseUrl/manga').replace(queryParameters: queryParams);
    
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((m) => Manga.fromJson(m)).toList();
    }
    throw Exception('Failed to load recent mangas');
  }

  Future<List<Manga>> searchMangas(String query, {String lang = 'all'}) async {
    Map<String, dynamic> queryParams = {
      'title': query,
      'limit': '25',
      'includes[]': 'cover_art',
      'order[relevance]': 'desc',
    };
    if (lang != 'all') {
      queryParams['availableTranslatedLanguage[]'] = lang;
    }

    final uri = Uri.parse('$mangadexBaseUrl/manga').replace(queryParameters: queryParams);
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((m) => Manga.fromJson(m)).toList();
    }
    throw Exception('Failed to search mangas');
  }

  // Explorador por Categoria
  Future<List<Manga>> getMangasByCategory(String categoryValue, {String lang = 'all', bool isDemographic = false}) async {
    Map<String, dynamic> queryParams = {
      'limit': '25',
      'includes[]': 'cover_art',
      'order[followedCount]': 'desc',
    };
    
    if (isDemographic) {
       queryParams['publicationDemographic[]'] = categoryValue; // ex: 'shounen'
    } else {
       queryParams['includedTags[]'] = categoryValue; // ex: UUID
    }

    if (lang != 'all') {
      queryParams['availableTranslatedLanguage[]'] = lang;
    }

    final uri = Uri.parse('$mangadexBaseUrl/manga').replace(queryParameters: queryParams);
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final List data = json['data'] ?? [];
      return data.map((m) => Manga.fromJson(m)).toList();
    }
    throw Exception('Failed to load category mangas');
  }

  // Get User Engagement Statistics for a Manga
  Future<Map<String, dynamic>> getMangaStatistics(String mangaId) async {
    final uri = Uri.parse('$mangadexBaseUrl/statistics/manga/$mangaId');
    try {
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final stats = json['statistics']?[mangaId];
        if (stats != null) {
          final rating = stats['rating']?['average'] ?? 0.0;
          final follows = stats['follows'] ?? 0;
          return {'rating': (rating as num).toDouble(), 'follows': follows};
        }
      }
    } catch (_) {}
    return {'rating': 0.0, 'follows': 0}; // Default failsafe
  }

  Future<List<Chapter>> getChapters(String mangaId, {String? language}) async {
    List<Chapter> allChapters = [];
    int offset = 0;
    int limit = 500;
    int total = 1;

    while (offset < total) {
      Map<String, dynamic> queryParams = {
        'limit': limit.toString(),
        'offset': offset.toString(),
        'order[chapter]': 'desc',
      };
      if (language != null && language != 'all') {
        queryParams['translatedLanguage[]'] = language;
      }

      final uri = Uri.parse('$mangadexBaseUrl/manga/$mangaId/feed').replace(queryParameters: queryParams);
      final response = await http.get(uri);
      
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        total = json['total'] ?? 0;
        final List data = json['data'] ?? [];
        
        if (data.isEmpty) break; // Evitar loops vazios
        allChapters.addAll(data.map((c) => Chapter.fromJson(c)).toList());
        offset += limit;
      } else {
        break; // Em caso nulo ou limit rate fallbacks, retorna o que obteve.
      }
    }
    
    // Sort Locally Descending para garantir ordenação após união de massivas chamadas
    allChapters.sort((a, b) {
      final numA = double.tryParse(a.chapterNumber) ?? -1;
      final numB = double.tryParse(b.chapterNumber) ?? -1;
      return numB.compareTo(numA);
    });

    return allChapters;
  }

  // Fetch First Chapter Preview Page
  Future<Map<String, dynamic>> getChapter1Preview(String mangaId, String lang) async {
    Map<String, dynamic> queryParams = {
      'limit': '1',
      'order[chapter]': 'asc',
    };
    if (lang != 'all') {
      queryParams['translatedLanguage[]'] = lang;
    }

    final uri = Uri.parse('$mangadexBaseUrl/manga/$mangaId/feed').replace(queryParameters: queryParams);
    
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body)['data'] as List;
      if (data.isNotEmpty) {
        final chapterData = data.first;
        final chId = chapterData['id'];
        final chNum = chapterData['attributes']?['chapter'] ?? '?';
        final lang = chapterData['attributes']?['translatedLanguage'] ?? 'en';
        
        final pagesResp = await http.get(Uri.parse('$mangadexBaseUrl/at-home/server/$chId'));
        if (pagesResp.statusCode == 200) {
          final pData = jsonDecode(pagesResp.body);
          final baseUrl = pData['baseUrl'];
          final hash = pData['chapter']['hash'];
          final pagesList = pData['chapter']['data'] as List;
          if (pagesList.isNotEmpty) {
            return {
              'chapterId': chId,
              'chapterNumber': chNum,
              'language': lang,
              'imageUrl': '$baseUrl/data/$hash/${pagesList.first}',
              'chapterRaw': chapterData,
            };
          }
        }
      }
    }
    throw Exception('Preview Indisponível');
  }

  // Fetch pages for a chapter
  Future<List<String>> getChapterPages(String chapterId) async {
    final response = await http.get(Uri.parse('$mangadexBaseUrl/at-home/server/$chapterId'));
    if (response.statusCode == 200) {
      final json = jsonDecode(response.body);
      final baseUrl = json['baseUrl'];
      final chapterHash = json['chapter']['hash'];
      final List paramData = json['chapter']['data'];
      
      return paramData.map((page) => '$baseUrl/data/$chapterHash/$page').toList();
    }
    throw Exception('Failed to load pages');
  }
}
