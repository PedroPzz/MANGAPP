import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'screens/manga_list_screen.dart';
import 'services/api_service.dart';
import 'providers/favorites_provider.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;
  
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}

void main() {
  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>(create: (_) => ApiService()),
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        ChangeNotifierProvider<FavoritesProvider>(create: (_) => FavoritesProvider()),
      ],
      child: const MangaApp(),
    ),
  );
}

class MangaApp extends StatelessWidget {
  const MangaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    
    return MaterialApp(
      title: 'MANGAPP',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.brown,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFDFD1B8), // Bege escurecido
          elevation: 4,
          shadowColor: Colors.black12,
          foregroundColor: Colors.black87,
          iconTheme: IconThemeData(color: Colors.black87),
        ),
        textTheme: const TextTheme(
           bodyMedium: TextStyle(color: Colors.black87),
           bodyLarge: TextStyle(color: Colors.black87),
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: Colors.transparent,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF2C1F1A), // Café Escuro
          elevation: 4,
          shadowColor: Colors.black45,
        ),
      ),
      builder: (context, child) {
        final isDarkMode = themeProvider.isDarkMode;
        final bgColor = isDarkMode ? const Color(0xFF101010) : const Color(0xFFEBE1D0); 
        final bgAsset = isDarkMode ? 'assets/manga_bg_dark.png' : 'assets/manga_bg_light.png';
        
        return Container(
          color: bgColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Opacity(
                opacity: isDarkMode ? 0.4 : 0.6, // Alta visibilidade pois as imagens já são suaves
                child: Image.asset(
                  bgAsset,
                  repeat: ImageRepeat.repeat,
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                ),
              ),
              if (child != null) child,
            ],
          ),
        );
      },
      home: const MangaListScreen(),
    );
  }
}
