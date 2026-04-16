import 'dart:ui';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../models/manga.dart';
import '../models/chapter.dart';
import '../services/api_service.dart';
import '../providers/favorites_provider.dart';
import 'reader_screen.dart';
import '../main.dart'; // for ThemeProvider

class MangaDetailsScreen extends StatefulWidget {
  final Manga manga;
  const MangaDetailsScreen({super.key, required this.manga});

  @override
  State<MangaDetailsScreen> createState() => _MangaDetailsScreenState();
}

class _MangaDetailsScreenState extends State<MangaDetailsScreen> {
  String _selectedLang = 'all'; 
  late Future<List<Chapter>> _chaptersFuture;
  bool _initialized = false;
  
  String _activeSynopsis = '';
  bool _isTranslating = false;

  double _rating = 0.0;
  int _follows = 0;

  final Map<String, String> _languageMap = {
    'all': '🌍 Todos',
    'en': '🇺🇸 Inglês',
    'pt-br': '🇧🇷 Português (BR)',
    'pt': '🇵🇹 Português',
    'es': '🇪🇸 Espanhol',
    'es-la': '🇲🇽 Espanhol (LATAM)',
    'fr': '🇫🇷 Francês',
    'it': '🇮🇹 Italiano',
    'de': '🇩🇪 Alemão',
    'ru': '🇷🇺 Russo',
    'ja': '🇯🇵 Japonês',
    'zh': '🇨🇳 Chinês',
    'zh-hk': '🇭🇰 Chinês (HK)',
    'zh-ro': '🇹🇼 Chinês (Rom)',
    'ko': '🇰🇷 Coreano',
    'id': '🇮🇩 Indonésio',
    'th': '🇹🇭 Tailandês',
    'tr': '🇹🇷 Turco',
    'vi': '🇻🇳 Vietnamita',
    'ar': '🇸🇦 Árabe',
    'pl': '🇵🇱 Polonês',
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final globalLang = context.read<FavoritesProvider>().globalLanguage;
      
      if (widget.manga.availableTranslatedLanguages.contains(globalLang)) {
        _selectedLang = globalLang;
      } else if (globalLang == 'pt-br' && widget.manga.availableTranslatedLanguages.contains('pt')) {
        _selectedLang = 'pt';
      }

      _fetchChapters();
      _prepareSynopsis(globalLang);
      _fetchStatistics();
    }
  }

  Future<void> _fetchStatistics() async {
    final stats = await context.read<ApiService>().getMangaStatistics(widget.manga.id);
    if (mounted) {
      setState(() {
        _rating = stats['rating'];
        _follows = stats['follows'];
      });
    }
  }

  Future<void> _prepareSynopsis(String targetLang) async {
    final nativeSyn = widget.manga.getSynopsis(targetLang);
    if (nativeSyn.isNotEmpty) {
      setState(() => _activeSynopsis = nativeSyn);
      return;
    }

    final fallbackSyn = widget.manga.getSynopsis('en');
    if (fallbackSyn.isEmpty) {
      setState(() => _activeSynopsis = 'Sem sinopse disponível.');
      return;
    }

    setState(() => _isTranslating = true);
    
    final code = targetLang == 'pt-br' ? 'pt' : targetLang;
    try {
      final url = 'https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl=$code&dt=t&q=${Uri.encodeComponent(fallbackSyn)}';
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);
        final translatedText = (data[0] as List).map((e) => e[0].toString()).join('');
        if (mounted) setState(() => _activeSynopsis = translatedText);
      } else {
        if (mounted) setState(() => _activeSynopsis = fallbackSyn); 
      }
    } catch (e) {
      if (mounted) setState(() => _activeSynopsis = fallbackSyn); 
    } finally {
      if (mounted) setState(() => _isTranslating = false);
    }
  }

  void _fetchChapters() {
    setState(() {
      _chaptersFuture = context.read<ApiService>().getChapters(
            widget.manga.id,
            language: _selectedLang,
          );
    });
  }

  String _formatFollows(int follows) {
    if (follows >= 1000000) return '${(follows / 1000000).toStringAsFixed(1)}M';
    if (follows >= 1000) return '${(follows / 1000).toStringAsFixed(1)}K';
    return follows.toString();
  }

  @override
  Widget build(BuildContext context) {
    final favProvider = context.watch<FavoritesProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isFav = favProvider.isFavorite(widget.manga.id);
    
    final primary = Theme.of(context).primaryColor;
    final available = ['all', ...widget.manga.availableTranslatedLanguages];

    return Scaffold(
      backgroundColor: themeProvider.isDarkMode ? const Color(0xFF151515) : const Color(0xFFF7F2EB),
      body: CustomScrollView(
        slivers: [
          // Glassmorphism Header
          SliverAppBar(
            expandedHeight: 380,
            pinned: true,
            actions: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                  child: Icon(isFav ? Icons.favorite : Icons.favorite_border, color: Colors.redAccent, size: 22)
                ),
                onPressed: () {
                  favProvider.toggleFavorite(widget.manga);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isFav ? 'Removido dos favoritos' : 'Salvo nos favoritos')));
                },
              )
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Blurred Background
                  CachedNetworkImage(
                    imageUrl: widget.manga.proxiedCoverUrl,
                    fit: BoxFit.cover,
                  ),
                  BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
                    child: Container(color: (themeProvider.isDarkMode ? Colors.black : Colors.white).withOpacity(0.6)),
                  ),
                  // Gradient Overlay (Soft Transition to Content)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent, 
                          themeProvider.isDarkMode ? const Color(0xFF151515) : const Color(0xFFF7F2EB)
                        ],
                        stops: const [0.5, 1.0],
                      ),
                    ),
                  ),
                  // Foreground Cover
                  Positioned(
                    bottom: 30,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        Container(
                          width: 140,
                          height: 200,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 15, offset: Offset(0, 8))],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CachedNetworkImage(
                            imageUrl: widget.manga.proxiedCoverUrl,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
          
          // Content
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Title and Author
                  Text(
                    widget.manga.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.1),
                  ),
                  if (widget.manga.author != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Por ${widget.manga.author}', 
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16, color: primary, fontWeight: FontWeight.w600)
                      ),
                    ),
                  
                  const SizedBox(height: 16),

                  // Metadata Row (Stats + Year/Status)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Rating
                      if (_rating > 0) ...[
                         Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                         const SizedBox(width: 4),
                         Text(_rating.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                         const SizedBox(width: 16),
                      ],
                      // Follows
                      if (_follows > 0) ...[
                         Icon(Icons.visibility, color: Colors.grey, size: 18),
                         const SizedBox(width: 4),
                         Text(_formatFollows(_follows), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                         const SizedBox(width: 16),
                      ],
                      
                      // Status Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: widget.manga.status == 'ongoing' ? Colors.green.withOpacity(0.15) : Colors.blue.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8)
                        ),
                        child: Text(
                          widget.manga.status.toUpperCase(), 
                          style: TextStyle(
                            color: widget.manga.status == 'ongoing' ? Colors.green : Colors.blue,
                            fontWeight: FontWeight.w900,
                            fontSize: 10
                          )
                        ),
                      ),
                      
                      if (widget.manga.year != null) ...[
                         const SizedBox(width: 8),
                         Container(
                           padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                           decoration: BoxDecoration(color: Colors.grey.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                           child: Text('${widget.manga.year}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10)),
                         )
                      ]
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Tags / Demographics
                  if (widget.manga.tags.isNotEmpty || (widget.manga.demographic != null && widget.manga.demographic != 'none' && widget.manga.demographic!.trim().isNotEmpty))
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        if (widget.manga.demographic != null && widget.manga.demographic != 'none' && widget.manga.demographic!.trim().isNotEmpty)
                          Chip(
                            label: Text(widget.manga.demographic!.toUpperCase()),
                            backgroundColor: primary.withOpacity(0.1),
                            labelStyle: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 11),
                            visualDensity: VisualDensity.compact,
                          ),
                        ...widget.manga.tags.take(6).map((tag) => Chip(
                          label: Text(tag, style: const TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                        )).toList()
                      ],
                    ),

                  const SizedBox(height: 24),
                  
                  // Synopsis
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                       color: Theme.of(context).cardColor,
                       borderRadius: BorderRadius.circular(16),
                       boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))]
                    ),
                    child: _isTranslating 
                      ? const Center(child: CircularProgressIndicator())
                      : SingleChildScrollView(
                          child: Text(
                            _activeSynopsis,
                            style: const TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ),
                  ),

                  const SizedBox(height: 32),
                  const Divider(),
                  const SizedBox(height: 16),
                  
                  // Language Filter Row
                  const Text('Filtrar Capítulos por Idioma', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: available.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final code = available[index];
                        final isSelected = _selectedLang == code;
                        final name = _languageMap[code] ?? code.toUpperCase();
                        
                        return ActionChip(
                          label: Text(name),
                          backgroundColor: isSelected ? primary : Colors.grey.withOpacity(0.15),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : (themeProvider.isDarkMode ? Colors.white : Colors.black),
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
                          ),
                          onPressed: () {
                            setState(() {
                              _selectedLang = code;
                              _fetchChapters();
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // Chapters List
          FutureBuilder<List<Chapter>>(
            future: _chaptersFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
              } else if (snapshot.hasError) {
                return const SliverFillRemaining(child: Center(child: Text('Erro ao carregar capítulos.')));
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const SliverFillRemaining(child: Center(child: Text('Nenhum capítulo disponível nesta língua.')));
              }

              final chapters = snapshot.data!;
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final chapter = chapters[index];
                    final isRead = favProvider.isChapterRead(chapter.id);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      leading: CircleAvatar(
                        backgroundColor: isRead ? Colors.green.withOpacity(0.2) : primary.withOpacity(0.1),
                        child: Text(
                          chapter.language.toUpperCase(),
                          style: TextStyle(
                            fontSize: 12, 
                            fontWeight: FontWeight.bold,
                            color: isRead ? Colors.green : primary
                          ),
                        ),
                      ),
                      title: Text(
                          'Capítulo ${chapter.chapterNumber.isNotEmpty ? chapter.chapterNumber : "?"}',
                          style: TextStyle(fontWeight: isRead ? FontWeight.normal : FontWeight.bold),
                      ),
                      subtitle: chapter.title.isNotEmpty ? Text(chapter.title, maxLines: 1, overflow: TextOverflow.ellipsis) : null,
                      trailing: IconButton(
                        icon: Icon(
                          isRead ? Icons.check_circle : Icons.circle_outlined,
                          color: isRead ? Colors.green : Colors.grey,
                        ),
                        tooltip: isRead ? 'Marcar como não lido' : 'Marcar como lido',
                        onPressed: () {
                           favProvider.toggleChapterRead(chapter.id);
                        },
                      ),
                      onTap: () {
                        // Ao ler efetivamente, marcamos direto se nao estiver marcado
                        if (!isRead) favProvider.toggleChapterRead(chapter.id);
                        
                        favProvider.setLastOpenedReader(widget.manga, chapter.chapterNumber);
                        // Compatibility with classic drawer
                        favProvider.saveProgress(widget.manga.id, chapter.chapterNumber);
                        
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ReaderScreen(chapter: chapter)),
                        );
                      },
                    );
                  },
                  childCount: chapters.length,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
