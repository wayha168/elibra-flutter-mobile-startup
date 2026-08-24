/// Base URL for the E-Libra REST API (Axios-style client uses Dio under the hood).
/// All paths are relative to `/api/v1/` — never call admin-only routes from this app.
class ApiConstants {
  // Keep trailing slash so relative paths resolve under /api/v1/
  static const baseUrl = 'https://elibra.skinme.store/api/v1/';

  // ── Auth (public) ──────────────────────────────────────────────
  static const login = 'login';
  static const logout = 'logout';
  static const register = 'register';
  static const createAccount = 'create-account';
  static const googleConfig = 'auth/google/config';
  static const googleAuth = 'auth/google';

  // ── Current user (auth) ────────────────────────────────────────
  static const me = 'me';
  static const userProfile = 'user/profile';
  // Spec: GET /user/purchases — also try plural alias if needed.
  static const purchases = 'user/purchases';
  static const purchasesAlt = 'users/purchases';
  static const subscribe = 'user/subscribe';
  static const unsubscribe = 'user/unsubscribe';
  static const permissions = 'permissions';

  // ── Catalog (public) ───────────────────────────────────────────
  static const books = 'books';
  static const playlists = 'playlists';
  static const authors = 'authors';
  static const categories = 'categories';
  static const images = 'images';
  static const recommendations = 'recommendations';
  static const recommendationsPopular = 'recommendations/popular';
  static const search = 'search';
  static const searchTopSelling = 'search/top-selling';
  static const stripeConfig = 'stripe/config';

  // ── Notifications / chat / presence (auth) ─────────────────────
  static const notifications = 'notifications';
  static const notificationsReadAll = 'notifications/read-all';
  static const chat = 'chat';
  static const chatMessages = 'chat/messages';
  static const presenceHeartbeat = 'presence/heartbeat';
  static const paywayStatus = 'payway/status';

  /// Absolute URL for a stored image id (Bearer auth may be required).
  static String? imageUrl(String? imageId) {
    if (imageId == null || imageId.isEmpty) return null;
    return '$baseUrl$images/$imageId';
  }

  static String category(String id) => '$categories/$id';
  static String author(String id) => '$authors/$id';
  static String image(String id) => '$images/$id';
  static String notificationRead(String id) => '$notifications/$id/read';

  static String bookBuy(String id) => '$books/$id/buy';
  static String bookPreview(String id) => '$books/$id/preview';
  static String bookComments(String id) => '$books/$id/comments';
  static String bookLikes(String id) => '$books/$id/likes';
  static String bookFeedback(String id) => '$books/$id/feedback';
  static String bookLike(String id) => '$books/$id/like';
  static String bookPaymentOptions(String id) => '$books/$id/payment-options';
  static String bookRequestAccess(String id) => '$books/$id/request-access';
  static String bookProgress(String id) => '$books/$id/progress';
  static String bookRead(String id) => '$books/$id/read';
  static String bookDownload(String id) => '$books/$id/download';
  static String bookPdf(String id) => '$books/$id/pdf';
  static String playlist(String id) => '$playlists/$id';
  static String playlistBooks(String id) => '$playlists/$id/books';

  /// Allowed FE role names / slugs (case-insensitive).
  static const userRoleNames = {'user', 'users', 'reader', 'member', 'author'};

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
