/// Base URL for the E-Libra REST API (Axios-style client uses Dio under the hood).
class ApiConstants {
  static const baseUrl = 'https://elibra.skinme.store/v1/';

  // Auth
  static const login = 'auth/login';
  static const logout = 'auth/logout';
  static const me = 'auth/me';
  static const register = 'auth/register';

  // Example resources — adjust paths to match your backend routes.
  static const books = 'books';
  static const schools = 'schools';
  static const categories = 'categories';
}
