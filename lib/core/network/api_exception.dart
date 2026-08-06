import 'package:dio/dio.dart';

class ApiException implements Exception {
  ApiException({
    required this.message,
    this.statusCode,
    this.errors,
  });

  final String message;
  final int? statusCode;
  final Map<String, dynamic>? errors;

  factory ApiException.fromDio(DioException error) {
    final status = error.response?.statusCode;
    final data = error.response?.data;

    String message = error.message ?? 'Network error';
    Map<String, dynamic>? errors;

    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      message = (map['message'] ?? map['error'] ?? message).toString();
      final rawErrors = map['errors'];
      if (rawErrors is Map) {
        errors = Map<String, dynamic>.from(rawErrors);
      }
    } else if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      message = 'Request timed out. Check your connection.';
    } else if (error.type == DioExceptionType.connectionError) {
      message = 'Unable to reach the server.';
    }

    return ApiException(
      message: message,
      statusCode: status,
      errors: errors,
    );
  }

  /// Flatten Laravel `errors` map into a single message for toasts.
  String get displayMessage {
    if (errors == null || errors!.isEmpty) return message;
    final parts = <String>[];
    errors!.forEach((key, value) {
      if (value is List && value.isNotEmpty) {
        parts.add(value.first.toString());
      } else if (value != null) {
        parts.add(value.toString());
      }
    });
    if (parts.isEmpty) return message;
    return parts.join('\n');
  }

  String? fieldError(String field) {
    final value = errors?[field];
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  @override
  String toString() => 'ApiException($statusCode): $message';
}
