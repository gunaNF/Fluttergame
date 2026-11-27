import 'package:flutter/material.dart';
import '../models/game_library_model.dart';
import '../pages/game_detail_page.dart';
import '../pages/home_page.dart';
import '../pages/login_page.dart';
import '../pages/profile_about_page.dart'; // <-- IMPORT HALAMAN PROFIL BARU
import '../pages/register_page.dart';
import '../pages/splash_screen.dart';

class AppRouting {
  static const String splash = '/';
  static const String home = '/home';
  static const String login = '/login';
  static const String register = '/register';
  static const String gameDetail = '/game-detail';
  static const String profileAbout = '/profile-about'; // <-- KONSTANTA RUTE PROFIL

  static Route generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return MaterialPageRoute(builder: (_) => const SplashScreen());
      case home:
        return MaterialPageRoute(builder: (_) => const HomePage());
      case login:
        return MaterialPageRoute(builder: (_) => const LoginPage());
      case register:
        return MaterialPageRoute(builder: (_) => const RegisterPage());
      case profileAbout: // <-- CASE UNTUK HALAMAN PROFIL & TENTANG PEMBUAT
        return MaterialPageRoute(builder: (_) => const ProfileAboutPage());
      case gameDetail:
        final rawArgs = settings.arguments;
        Map? catalogMap;
        GameLibraryModel? savedGame;

        if (rawArgs is Map) {
          final rawCatalog = rawArgs['catalogGame'];
          if (rawCatalog is Map) {
            catalogMap = rawCatalog;
          }
          final rawSaved = rawArgs['savedGame'];
          if (rawSaved is GameLibraryModel) {
            savedGame = rawSaved;
          }
        }

        return MaterialPageRoute(
          builder: (_) => GameDetailPage(
            catalogGame: catalogMap,
            savedGame: savedGame,
          ),
        );
      default:
        return MaterialPageRoute(builder: (_) => const HomePage());
    }
  }
}