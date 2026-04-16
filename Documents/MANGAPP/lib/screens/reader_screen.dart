import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/chapter.dart';
import '../services/api_service.dart';

class ReaderScreen extends StatefulWidget {
  final Chapter chapter;

  const ReaderScreen({super.key, required this.chapter});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late Future<List<String>> _pagesFuture;
  final ScrollController _scrollController = ScrollController();
  bool _isZenMode = false;
  bool _uiVisible = true;

  @override
  void initState() {
    super.initState();
    _pagesFuture = context.read<ApiService>().getChapterPages(widget.chapter.id);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); // Reseta para o padrao normal caso fechado
    super.dispose();
  }

  void _toggleZenMode(bool enable) {
    setState(() {
      _isZenMode = enable;
      _uiVisible = !enable;
    });
    if (enable) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _handleTap(TapUpDetails details, BoxConstraints constraints) {
    final screenWidth = constraints.maxWidth;
    final screenHeight = constraints.maxHeight;
    final tapX = details.globalPosition.dx;
    final tapY = details.globalPosition.dy;

    // Se clicar bem no centro (zona morta de 30%), alterna os controles (ZenMode)
    if (tapX > screenWidth * 0.35 && tapX < screenWidth * 0.65 && tapY > screenHeight * 0.35 && tapY < screenHeight * 0.65) {
      setState(() {
        _uiVisible = !_uiVisible;
      });
      return; // Clicou no centro, exibe/esconde UI, não rola a tela.
    }

    if (!_isZenMode) return; // Nao permite rolagem fisica enquanto o Modo Zen nao estiver setado como Padrao de Leitura.
    
    final currentOffset = _scrollController.offset;
    final scrollAmount = screenHeight * 0.8; // Rola 80% da tela pra facilitar acompanhamento

    if (tapX > screenWidth * 0.5) {
      // Tocou na Direita -> Rolar pra baixo
      _scrollController.animateTo(
        (currentOffset + scrollAmount).clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } else {
      // Tocou na Esquerda -> Rolar pra cima
      _scrollController.animateTo(
        (currentOffset - scrollAmount).clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            fit: StackFit.expand,
            children: [
              // Área do Leitor
              GestureDetector(
                onTapUp: (details) => _handleTap(details, constraints),
                child: FutureBuilder<List<String>>(
                  future: _pagesFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    } else if (snapshot.hasError) {
                      return Center(child: Text('Erro: ${snapshot.error}', style: const TextStyle(color: Colors.white)));
                    } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(child: Text('Nenhuma página.', style: TextStyle(color: Colors.white)));
                    }

                    final pages = snapshot.data!;
                    return ListView.builder(
                      controller: _scrollController,
                      itemCount: pages.length,
                      itemBuilder: (context, index) {
                        return CachedNetworkImage(
                          imageUrl: pages[index],
                          fit: BoxFit.fitWidth,
                          width: double.infinity,
                          placeholder: (context, url) => Container(
                            height: 400,
                            color: Colors.grey[900],
                            child: const Center(child: CircularProgressIndicator()),
                          ),
                          errorWidget: (context, url, error) => Container(
                            height: 400,
                            color: Colors.grey[900],
                            child: const Icon(Icons.broken_image, color: Colors.white, size: 50),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              // Top AppBar Overlay (Clássica)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                top: _uiVisible ? 0 : -100,
                left: 0,
                right: 0,
                child: Container(
                  height: 90,
                  padding: const EdgeInsets.only(top: 40, left: 8, right: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Text(
                          'Cap ${widget.chapter.chapterNumber} | ${widget.chapter.language.toUpperCase()}',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Overlay Toolbar (Setup do Leitor)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                bottom: _uiVisible ? 0 : -120,
                left: 0,
                right: 0,
                child: Container(
                  height: 100,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, Colors.black.withOpacity(0.9)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    )
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Estilo de Navegação', style: TextStyle(color: Colors.white54, fontSize: 12)),
                          SizedBox(height: 4),
                          Text('Modo Zen (Scroll Híptico)', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Switch(
                        value: _isZenMode,
                        activeColor: Colors.amber,
                        onChanged: (val) => _toggleZenMode(val),
                      )
                    ],
                  ),
                ),
              )
            ],
          );
        },
      ),
    );
  }
}
