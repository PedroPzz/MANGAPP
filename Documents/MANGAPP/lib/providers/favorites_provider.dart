import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/manga.dart';

class FavoritesProvider extends ChangeNotifier {
  List<Manga> _favorites = [];
  String _globalLanguage = 'pt-br';
  Set<String> _readChapters = {};
  Map<String, String> _readProgress = {};
  
  Manga? _lastOpenedManga;
  String? _lastOpenedChapterNum;

  List<Manga> get favorites => _favorites;
  String get globalLanguage => _globalLanguage;
  Set<String> get readChapters => _readChapters;
  Manga? get lastOpenedManga => _lastOpenedManga;
  String? get lastOpenedChapterNum => _lastOpenedChapterNum;

  FavoritesProvider() {
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    
    _globalLanguage = prefs.getString('globalLanguage') ?? 'pt-br';

    final favList = prefs.getStringList('favorites') ?? [];
    try {
      _favorites = favList.map((str) => Manga.fromJson(jsonDecode(str))).toList();
    } catch (e) {
      // Ignora falhas de parse de caches velhos corrompidos
    }

    final readList = prefs.getStringList('read_chapters') ?? [];
    _readChapters = readList.toSet();
    
    final progressStr = prefs.getString('progress') ?? '{}';
    _readProgress = Map<String, String>.from(jsonDecode(progressStr));

    final cachedMangaStr = prefs.getString('lastOp_manga');
    if (cachedMangaStr != null) {
      try {
         _lastOpenedManga = Manga.fromJson(jsonDecode(cachedMangaStr));
      } catch (_) {}
    }
    _lastOpenedChapterNum = prefs.getString('lastOp_cnumber');
    
    notifyListeners();
  }

  Future<void> setGlobalLanguage(String lang) async {
    _globalLanguage = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('globalLanguage', lang);
    notifyListeners();
  }

  bool isFavorite(String id) {
    return _favorites.any((m) => m.id == id);
  }

  Future<void> toggleFavorite(Manga manga) async {
    if (isFavorite(manga.id)) {
      _favorites.removeWhere((m) => m.id == manga.id);
    } else {
      _favorites.add(manga);
    }
    
    final prefs = await SharedPreferences.getInstance();
    final favList = _favorites.map((m) => jsonEncode(m.toJson())).toList();
    await prefs.setStringList('favorites', favList);
    notifyListeners();
  }

  bool isChapterRead(String chapterId) {
    return _readChapters.contains(chapterId);
  }

  Future<void> toggleChapterRead(String chapterId) async {
    if (_readChapters.contains(chapterId)) {
      _readChapters.remove(chapterId);
    } else {
      _readChapters.add(chapterId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('read_chapters', _readChapters.toList());
    notifyListeners();
  }

  Future<void> saveProgress(String mangaId, String chapterId) async {
    _readProgress[mangaId] = chapterId;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('progress', jsonEncode(_readProgress));
    notifyListeners();
  }

  Future<void> setLastOpenedReader(Manga manga, String chapterNum) async {
    _lastOpenedManga = manga;
    _lastOpenedChapterNum = chapterNum;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lastOp_manga', jsonEncode(manga.toJson()));
    await prefs.setString('lastOp_cnumber', chapterNum);
    notifyListeners();
  }

  String? getProgress(String mangaId) {
    return _readProgress[mangaId];
  }
}

