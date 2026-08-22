import 'package:flutter/material.dart';
import 'package:elibra_app/features/auth/presentation/login_page.dart';
import 'package:elibra_app/features/auth/presentation/register_page.dart';
import 'package:elibra_app/features/authors/presentation/author_detail_page.dart';
import 'package:elibra_app/features/authors/presentation/authors_list_page.dart';
import 'package:elibra_app/features/books/presentation/book_detail_page.dart';
import 'package:elibra_app/features/books/presentation/book_reader_page.dart';
import 'package:elibra_app/features/books/presentation/books_list_page.dart';
import 'package:elibra_app/features/books/presentation/search_page.dart';
import 'package:elibra_app/features/home/presentation/home_shell.dart';
import 'package:elibra_app/features/intro/presentation/first_access_intro_page.dart';
import 'package:elibra_app/features/notifications/presentation/notifications_page.dart';
import 'package:elibra_app/features/playlists/presentation/playlist_detail_page.dart';
import 'package:elibra_app/features/profile/presentation/profile_detail_page.dart';
import 'package:elibra_app/features/support/presentation/support_chat_page.dart';

class AppRoutes {
  static const intro = '/intro';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const books = '/books';
  static const authors = '/authors';
  static const authorDetail = '/author-detail';
  static const search = '/search';
  static const bookDetail = '/book-detail';
  static const bookReader = '/book-reader';
  static const playlistDetail = '/playlist-detail';
  static const profileDetail = '/profile-detail';
  static const notifications = '/notifications';
  static const supportChat = '/support-chat';
}

class AppRouter {
  static final navigatorKey = GlobalKey<NavigatorState>();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.intro:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const FirstAccessIntroPage(),
        );
      case AppRoutes.login:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const LoginPage(),
        );
      case AppRoutes.register:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const RegisterPage(),
        );
      case AppRoutes.home:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const HomeShell(),
        );
      case AppRoutes.books:
        final category = settings.arguments is String
            ? settings.arguments as String
            : 'All';
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BooksListPage(initialCategory: category),
        );
      case AppRoutes.authors:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const AuthorsListPage(),
        );
      case AppRoutes.authorDetail:
        final authorId = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => AuthorDetailPage(authorId: authorId),
        );
      case AppRoutes.search:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const SearchPage(),
        );
      case AppRoutes.bookDetail:
        final bookId = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BookDetailPage(bookId: bookId),
        );
      case AppRoutes.playlistDetail:
        final playlistId = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => PlaylistDetailPage(playlistId: playlistId),
        );
      case AppRoutes.profileDetail:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const ProfileDetailPage(),
        );
      case AppRoutes.notifications:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const NotificationsPage(),
        );
      case AppRoutes.supportChat:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const SupportChatPage(),
        );
      case AppRoutes.bookReader:
        final args = settings.arguments;
        String bookId = '';
        var trial = false;
        if (args is String) {
          bookId = args;
        } else if (args is Map) {
          bookId = args['bookId']?.toString() ?? '';
          trial = args['trial'] == true;
        }
        return PageRouteBuilder(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 320),
          pageBuilder: (_, __, ___) =>
              BookReaderPage(bookId: bookId, trial: trial),
          transitionsBuilder: (_, animation, __, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(curved),
                child: child,
              ),
            );
          },
        );
      default:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const LoginPage(),
        );
    }
  }
}
