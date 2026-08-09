/// Base URL for the E-Libra REST API (Axios-style client uses Dio under the hood).
class ApiConstants {
  // Keep trailing slash so relative paths resolve under /api/v1/
  // static const baseUrl = 'https://elibra.skinme.store/v1/';
  static const baseUrl = 'https://elibra.skinme.store/api/v1/';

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
  static const library = 'library';
  static const purchases = 'purchases';
  static const subscribe = 'subscribe';
  static const unsubscribe = 'unsubscribe';

  /// Absolute URL for a stored image id (Bearer auth may be required).
  static String? imageUrl(String? imageId) {
    if (imageId == null || imageId.isEmpty) return null;
    return '$baseUrl$images/$imageId';
  }

  static String bookBuy(String id) => '$books/$id/buy';
  static String bookPreview(String id) => '$books/$id/preview';
  static String bookComments(String id) => '$books/$id/comments';
  static String bookLike(String id) => '$books/$id/like';
  static String bookProgress(String id) => '$books/$id/progress';
  static String bookRead(String id) => '$books/$id/read';
  static String bookDownload(String id) => '$books/$id/download';
  static String bookPdf(String id) => '$books/$id/pdf';

  /// Allowed FE role names / slugs (case-insensitive).
  static const userRoleNames = {
    'user',
    'users',
    'reader',
    'member',
    'author',
  };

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
