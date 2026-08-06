import 'package:flutter/material.dart';
import 'package:elibra_app/features/auth/presentation/login_page.dart';
import 'package:elibra_app/features/books/presentation/book_detail_page.dart';
import 'package:elibra_app/features/books/presentation/book_reader_page.dart';
import 'package:elibra_app/features/books/presentation/books_list_page.dart';
import 'package:elibra_app/features/home/presentation/home_shell.dart';
import 'package:elibra_app/features/profile/presentation/profile_detail_page.dart';

class AppRoutes {
  static const login = '/login';
  static const home = '/home';
  static const books = '/books';
  static const bookDetail = '/book-detail';
  static const bookReader = '/book-reader';
  static const profileDetail = '/profile-detail';
}

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.login:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const LoginPage(),
        );
      case AppRoutes.home:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const HomeShell(),
        );
      case AppRoutes.books:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const BooksListPage(),
        );
      case AppRoutes.bookDetail:
        final bookId = settings.arguments as String? ?? '';
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => BookDetailPage(bookId: bookId),
        );
      case AppRoutes.profileDetail:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const ProfileDetailPage(),
        );
      case AppRoutes.bookReader:
        final bookId = settings.arguments as String? ?? '';
        return PageRouteBuilder(
          settings: settings,
          transitionDuration: const Duration(milliseconds: 420),
          reverseTransitionDuration: const Duration(milliseconds: 320),
          pageBuilder: (_, __, ___) => BookReaderPage(bookId: bookId),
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
