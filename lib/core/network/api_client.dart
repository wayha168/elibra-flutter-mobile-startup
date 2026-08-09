import 'package:dio/dio.dart';
import 'package:elibra_app/core/auth/token_store.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';

/// App-wide HTTP client (Flutter equivalent of Axios).
///
/// Usage from any page / service:
/// ```dart
/// final res = await ApiClient.instance.get('books');
/// final books = res.data;
///
/// await ApiClient.instance.post('auth/login', data: {
///   'email': email,
///   'password': password,
/// });
/// ```
class ApiClient {
  ApiClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 45),
        sendTimeout: const Duration(seconds: 30),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = TokenStore.instance.token;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          options.headers['Accept'] = 'application/json';
          handler.next(options);
        },
        onError: (error, handler) {
          handler.next(error);
        },
      ),
    );
  }

  static final ApiClient instance = ApiClient._();

  /// Invoked after a 401 clears the local token (navigate to login).
  static void Function()? onUnauthorized;

  late final Dio _dio;

  /// Underlying Dio instance if you need advanced options.
  Dio get dio => _dio;

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _request(
      () => _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _request(
      () => _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _request(
      () => _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _request(
      () => _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _request(
      () => _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      ),
    );
  }

  Future<Response<T>> _request<T>(Future<Response<T>> Function() call) async {
    try {
      final response = await call();
      final status = response.statusCode ?? 0;
      if (status == 401) {
        await TokenStore.instance.clear();
        onUnauthorized?.call();
        throw ApiException(
          message: _messageFromBody(response.data) ?? 'Session expired. Sign in again.',
          statusCode: status,
          errors: _errorsFromBody(response.data),
        );
      }
      if (status >= 400) {
        throw ApiException(
          message: _messageFromBody(response.data) ?? 'Request failed ($status)',
          statusCode: status,
          errors: _errorsFromBody(response.data),
        );
      }
      return response;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401) {
        await TokenStore.instance.clear();
        onUnauthorized?.call();
      }
      throw ApiException.fromDio(e);
    }
  }

  static String? _messageFromBody(dynamic data) {
    if (data is Map) {
      final message = data['message'] ?? data['error'];
      if (message != null) return message.toString();
    }
    return null;
  }

  static Map<String, dynamic>? _errorsFromBody(dynamic data) {
    if (data is Map && data['errors'] is Map) {
      return Map<String, dynamic>.from(data['errors'] as Map);
    }
    return null;
  }
}
