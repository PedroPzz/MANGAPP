import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/manga.dart';
import '../services/api_service.dart';
import '../providers/favorites_provider.dart';
import '../screens/manga_details_screen.dart';

class ChapterPreviewSection extends StatefulWidget {
  final List<Manga> mangas;
  
  const ChapterPreviewSection({super.key, required this.mangas});

  @override
  State<ChapterPreviewSection> createState() => _ChapterPreviewSectionState();
}

class _ChapterPreviewSectionState extends State<ChapterPreviewSection> {
  int _selectedIndex = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollForward() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.offset + 200, 
        duration: const Duration(milliseconds: 400), 
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollBack() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        (_scrollController.offset - 200).clamp(0.0, double.infinity), 
        duration: const Duration(milliseconds: 400), 
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.mangas.isEmpty) return const SizedBox();
    
    final selectedManga = widget.mangas[_selectedIndex];
    final globalLang = context.watch<FavoritesProvider>().globalLanguage;
    final primaryColor = Colors.redAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Title and Scroll Controls
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('📖 Chapter 1 Preview', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.5)),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios, size: 18), 
                    onPressed: _scrollBack,
                    tooltip: 'Voltar',
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios, size: 18), 
                    onPressed: _scrollForward,
                    tooltip: 'Avançar',
                  ),
                ]
              )
            ],
          ),
        ),

        // Horizontal list of smaller covers (Infinite Loop)
        SizedBox(
          height: 110,
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: 10000, // Looping virtual infinito idêntico as Novidades
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final realIndex = index % widget.mangas.length;
              final manga = widget.mangas[realIndex];
              final isSelected = _selectedIndex == realIndex;
              return GestureDetector(
                onTap: () {
                  setState(() { _selectedIndex = realIndex; });
                },
                child: Container(
                  width: 75,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected ? Border.all(color: primaryColor, width: 3) : Border.all(color: Colors.transparent, width: 3),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: CachedNetworkImage(
                    imageUrl: manga.proxiedCoverUrl,
                    fit: BoxFit.cover,
                    placeholder: (c, url) => Container(color: Colors.grey.withOpacity(0.2)),
                  ),
                ),
              );
            },
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Quadro Lateral de Alto Enquadramento
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 400, // Alto e Imponente
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 3))],
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              // Left: Full Page Height Thumbnail
              AspectRatio(
                aspectRatio: 0.7, // Proporção exata de página nativa
                child: FutureBuilder<Map<String, dynamic>>(
                  future: context.read<ApiService>().getChapter1Preview(selectedManga.id, globalLang),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                       return Container(color: Colors.grey.withOpacity(0.1), child: const Center(child: CircularProgressIndicator()));
                    }
                    if (snap.hasError || !snap.hasData) {
                       // Obras licenciadas externamente não hospedam a imagem da página 1.
                       // Fazemos um graceful fallback pintando a capa original esticada majestosamente!
                       return CachedNetworkImage(
                         imageUrl: selectedManga.proxiedCoverUrl,
                         fit: BoxFit.cover,
                         alignment: Alignment.topCenter,
                       );
                    }
                    
                    final imgUrl = snap.data!['imageUrl'];
                    return CachedNetworkImage(
                      imageUrl: imgUrl,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    );
                  }
                ),
              ),

              // Right: Action Banner Area
              Expanded(
                child: Container(
                  color: primaryColor.withOpacity(0.04), // Fundo quase invisivel para dividir telas
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        selectedManga.title, 
                        maxLines: 3, 
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.2)
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Capítulo 1 • $globalLang', 
                          style: TextStyle(fontSize: 14, color: primaryColor, fontWeight: FontWeight.bold)
                        ),
                      ),
                      const Spacer(),
                      SizedBox(
                        height: 55, // Botãozão macio
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(context, MaterialPageRoute(builder: (_) => MangaDetailsScreen(manga: selectedManga)));
                          },
                          icon: const Icon(Icons.import_contacts, size: 22, color: Colors.white),
                          label: const Text('Ver Obra Completa', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ]
    );
  }
}
