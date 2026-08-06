/// Base URL for the E-Libra REST API (Axios-style client uses Dio under the hood).
class ApiConstants {
  // Keep trailing slash so relative paths resolve under /api/v1/
  // static const baseUrl = 'https://elibra.skinme.store/v1/';
  static const baseUrl = 'http://localhost:8000/api/v1/';

  // Auth — no leading slash (avoids Dio dropping /api/v1)
  static const login = 'login';
  static const logout = 'logout';
  static const me = 'me';
  static const register = 'register';
  static const createAccount = 'create-account';

  // Resources
  static const books = 'books';
  static const authors = 'authors';
  static const categories = 'categories';
  static const images = 'images';

  /// Absolute URL for a stored image id (Bearer auth may be required).
  static String? imageUrl(String? imageId) {
    if (imageId == null || imageId.isEmpty) return null;
    return '$baseUrl$images/$imageId';
  }

  /// Allowed FE role names / slugs (case-insensitive).
  static const userRoleNames = {'user', 'users', 'reader', 'member'};

  /// Blocked FE role names (admin / staff cannot use this app).
  static const blockedRoleNames = {
    'admin',
    'administrator',
    'superadmin',
    'super_admin',
    'staff',
    'moderator',
  };
}
