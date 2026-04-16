import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/manga.dart';
import '../services/api_service.dart';
import 'manga_details_screen.dart';
import 'favorites_drawer.dart';
import '../main.dart'; 
import '../widgets/chapter_preview_section.dart';
import '../providers/favorites_provider.dart';

class MangaListScreen extends StatefulWidget {
  const MangaListScreen({super.key});

  @override
  State<MangaListScreen> createState() => _MangaListScreenState();
}

class _MangaListScreenState extends State<MangaListScreen> {
  late Future<List<Manga>> _mangasFuture;
  late Future<List<Manga>> _recentFuture;
  
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _novidadesScroll = ScrollController();
  Timer? _debounce;
  bool _isSearching = false;
  String? _selectedCategoryName;

  final List<Map<String, dynamic>> _genreList = [
    {'name': 'Shounen', 'val': 'shounen', 'isDemo': true, 'icon': '⚔️'},
    {'name': 'Seinen', 'val': 'seinen', 'isDemo': true, 'icon': '🩸'},
    {'name': 'Shoujo', 'val': 'shoujo', 'isDemo': true, 'icon': '🌸'},
    {'name': 'Ação', 'val': '391b0423-d847-456f-aff0-8b0cfc03066b', 'isDemo': false, 'icon': '🔥'},
    {'name': 'Romance', 'val': '423e2eae-a7a2-4a8b-ac03-a8351462d71d', 'isDemo': false, 'icon': '💌'},
    {'name': 'Isekai', 'val': 'ace04997-f6aa-4bca-8e11-f5f2a9b40e56', 'isDemo': false, 'icon': '✨'},
    {'name': 'Comédia', 'val': '4d32cc48-9f00-4cca-9b5a-a839f0764984', 'isDemo': false, 'icon': '😂'},
    {'name': 'Terror', 'val': 'cdad5e68-92eb-489a-a74f-5bf4f3ce5ce6', 'isDemo': false, 'icon': '👻'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchHomeData();
  }

  void _fetchHomeData() {
    final lang = context.read<FavoritesProvider>().globalLanguage;
    if (_selectedCategoryName != null) {
      final spec = _genreList.firstWhere((e) => e['name'] == _selectedCategoryName);
      _mangasFuture = context.read<ApiService>().getMangasByCategory(spec['val'], lang: lang, isDemographic: spec['isDemo']);
      _recentFuture = Future.value([]); // hide recents when filtering genres for clarity
    } else {
      _mangasFuture = context.read<ApiService>().getTopMangas(lang: lang);
      _recentFuture = context.read<ApiService>().getRecentMangas(lang: lang);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _novidadesScroll.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      setState(() {
        if (query.isEmpty) {
          _fetchHomeData();
        } else {
          final lang = context.read<FavoritesProvider>().globalLanguage;
          _mangasFuture = context.read<ApiService>().searchMangas(query, lang: lang);
          _recentFuture = Future.value([]);
        }
      });
    });
  }

  void _scrollNovidadesForward() {
    if (_novidadesScroll.hasClients) {
      _novidadesScroll.animateTo(
        _novidadesScroll.offset + 200, 
        duration: const Duration(milliseconds: 400), 
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollNovidadesBack() {
    if (_novidadesScroll.hasClients) {
      _novidadesScroll.animateTo(
        (_novidadesScroll.offset - 200).clamp(0.0, double.infinity), 
        duration: const Duration(milliseconds: 400), 
        curve: Curves.easeOut,
      );
    }
  }

  Widget _buildContinueReadingBanner(Manga manga, String chapterNum, BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (context) => MangaDetailsScreen(manga: manga)));
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        height: 110,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 5))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(imageUrl: manga.proxiedCoverUrl, fit: BoxFit.cover),
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(color: Colors.black.withOpacity(0.5)),
            ),
            Row(
              children: [
                CachedNetworkImage(imageUrl: manga.proxiedCoverUrl, width: 80, fit: BoxFit.cover),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('CONTINUAR LENDO', style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                        const SizedBox(height: 4),
                        Text(manga.title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(color: Theme.of(context).primaryColor, borderRadius: BorderRadius.circular(6)),
                          child: Text('Capítulo $chapterNum', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                        )
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Icon(Icons.play_circle_fill, color: Colors.white, size: 40),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMangaCard(Manga manga) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MangaDetailsScreen(manga: manga)),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CachedNetworkImage(
              imageUrl: manga.proxiedCoverUrl,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(color: Theme.of(context).cardColor),
              errorWidget: (context, url, err) => Container(
                color: Theme.of(context).cardColor,
                child: const Icon(Icons.broken_image, color: Colors.grey),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.transparent, Colors.black.withOpacity(0.9)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Positioned(
              bottom: 8,
              left: 8,
              right: 8,
              child: Text(
                manga.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitle(String title, [Widget? trailing]) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final screenWidth = MediaQuery.of(context).size.width;
    
    int crossAxisCount = 2;
    if (screenWidth > 1200) crossAxisCount = 6;
    else if (screenWidth > 900) crossAxisCount = 5;
    else if (screenWidth > 600) crossAxisCount = 4;

    return Scaffold(
      drawer: const FavoritesDrawer(),
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'O que deseja ler?',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: themeProvider.isDarkMode ? Colors.white54 : Colors.black54),
                ),
                style: TextStyle(color: themeProvider.isDarkMode ? Colors.white : Colors.black),
                onChanged: _onSearchChanged,
              )
            : Row(
                children: [
                  Image.asset(
                    'assets/icon.png',
                    height: 32,
                    errorBuilder: (context, error, stackTrace) => const Icon(Icons.menu_book),
                  ),
                  const SizedBox(width: 12),
                  const Text('MANGAPP', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                ],
              ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            tooltip: 'Idioma',
            onSelected: (String lang) {
              context.read<FavoritesProvider>().setGlobalLanguage(lang);
              setState(() { _fetchHomeData(); }); // Refresh language
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(value: 'pt-br', child: Text('Português (BR)')),
              const PopupMenuItem<String>(value: 'en', child: Text('English')),
              const PopupMenuItem<String>(value: 'es', child: Text('Español')),
            ],
          ),
          IconButton(
            icon: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => themeProvider.toggleTheme(),
          ),
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                if (_isSearching) {
                  _isSearching = false;
                  _searchController.clear();
                  _fetchHomeData();
                } else {
                  _isSearching = true;
                }
              });
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Continue Reading Banner
          if (!_isSearching && context.watch<FavoritesProvider>().lastOpenedManga != null)
            SliverToBoxAdapter(
              child: _buildContinueReadingBanner(
                context.watch<FavoritesProvider>().lastOpenedManga!, 
                context.watch<FavoritesProvider>().lastOpenedChapterNum ?? '?', 
                context
              ),
            ),

          // Categorias / Gêneros
          if (!_isSearching)
            SliverToBoxAdapter(
              child: Container(
                height: 48,
                margin: const EdgeInsets.only(top: 16, bottom: 8),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _genreList.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final isSel = _selectedCategoryName == null;
                      return ActionChip(
                        label: const Text('🌍 TUDO'),
                        labelStyle: TextStyle(fontWeight: isSel ? FontWeight.w900 : FontWeight.normal, color: isSel ? Colors.white : null),
                        backgroundColor: isSel ? themeProvider.isDarkMode ? Colors.white24 : Colors.black87 : null,
                        elevation: isSel ? 4 : 0,
                        onPressed: () => setState(() { _selectedCategoryName = null; _fetchHomeData(); }),
                      );
                    }
                    final spec = _genreList[index - 1];
                    final isSel = _selectedCategoryName == spec['name'];
                    return ActionChip(
                      label: Text('${spec['icon']} ${spec['name']}'),
                      labelStyle: TextStyle(fontWeight: isSel ? FontWeight.w900 : FontWeight.normal, color: isSel ? Colors.white : null),
                      backgroundColor: isSel ? Theme.of(context).primaryColor : null,
                      elevation: isSel ? 4 : 0,
                      onPressed: () => setState(() { _selectedCategoryName = spec['name']; _fetchHomeData(); }),
                    );
                  },
                ),
              ),
            ),

          // Novidades Loop
          if (!_isSearching && _selectedCategoryName == null) ...[
            SliverToBoxAdapter(
              child: _buildTitle(
                '🔥 Novidades', 
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios, size: 18), 
                      onPressed: _scrollNovidadesBack,
                      tooltip: 'Voltar',
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios, size: 18), 
                      onPressed: _scrollNovidadesForward,
                      tooltip: 'Avançar',
                    ),
                  ]
                )
              ),
            ),
            SliverToBoxAdapter(
              child: FutureBuilder<List<Manga>>(
                future: _recentFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
                  } else if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                    return const SizedBox(height: 200, child: Center(child: Text('Nada recente encontrado.')));
                  }
                  
                  final items = snapshot.data!;
                  return SizedBox(
                    height: 220,
                    child: ListView.separated(
                      controller: _novidadesScroll,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: 10000, // Looping virtual infinito
                      separatorBuilder: (context, index) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final realIndex = index % items.length;
                        return SizedBox(
                          width: 140,
                          child: _buildMangaCard(items[realIndex]),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
          
          // Destaques / Resultados
          SliverToBoxAdapter(
            child: _buildTitle(_isSearching 
                ? '🔍 Resultados' 
                : _selectedCategoryName != null 
                    ? '📁 Explorar $_selectedCategoryName' 
                    : '⭐ Destaques'),
          ),

          FutureBuilder<List<Manga>>(
            future: _mangasFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
              } else if (snapshot.hasError) {
                return SliverFillRemaining(child: Center(child: Text('Erro ao carregar.')));
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const SliverFillRemaining(child: Center(child: Text('Nenhum mangá encontrado.')));
              }

              final mangas = snapshot.data!;
              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildMangaCard(mangas[index]),
                    childCount: mangas.length,
                  ),
                ),
              );
            },
          ),

          // Chapter 1 Previews Interativo
          if (!_isSearching) ...[
            SliverToBoxAdapter(child: const Divider(height: 40)),
            SliverToBoxAdapter(
              child: FutureBuilder<List<Manga>>(
                future: _mangasFuture,
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data!.isEmpty) return const SizedBox();
                  return ChapterPreviewSection(mangas: snapshot.data!);
                },
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ]
        ],
      ),
    );
  }
}

