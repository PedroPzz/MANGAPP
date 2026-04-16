import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/favorites_provider.dart';
import 'manga_details_screen.dart';

class FavoritesDrawer extends StatelessWidget {
  const FavoritesDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final favProvider = context.watch<FavoritesProvider>();
    final favorites = favProvider.favorites;

    return Drawer(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(top: 60, bottom: 20, left: 20),
            alignment: Alignment.centerLeft,
            color: Theme.of(context).appBarTheme.backgroundColor,
            child: const Text(
              'Meus Favoritos',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Divider(height: 1),
          // Lista
          Expanded(
            child: favorites.isEmpty
                ? const Center(
                    child: Text('Nenhum mangá favoritado ainda.'),
                  )
                : ListView.builder(
                    itemCount: favorites.length,
                    itemBuilder: (context, index) {
                      final manga = favorites[index];
                      final lastRead = favProvider.getProgress(manga.id);

                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: CachedNetworkImage(
                            imageUrl: manga.coverUrl,
                            width: 50,
                            height: 70,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, err) => const Icon(Icons.broken_image),
                          ),
                        ),
                        title: Text(
                          manga.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: lastRead != null
                            ? Text('Capítulo lido: $lastRead', style: const TextStyle(color: Colors.deepPurple))
                            : const Text('Não iniciado'),
                        onTap: () {
                          Navigator.pop(context); // close drawer
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => MangaDetailsScreen(manga: manga)),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
