import 'package:dio/dio.dart';
import 'package:elibra_app/core/network/api_constants.dart';
import 'package:elibra_app/core/network/api_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiConstants', () {
    test('builds resource paths without leading slash', () {
      expect(ApiConstants.bookBuy('abc'), 'books/abc/buy');
      expect(ApiConstants.bookRead('abc'), 'books/abc/read');
      expect(ApiConstants.bookDownload('abc'), 'books/abc/download');
      expect(ApiConstants.bookPdf('abc'), 'books/abc/pdf');
      expect(ApiConstants.bookProgress('abc'), 'books/abc/progress');
      expect(ApiConstants.imageUrl('img-1'), endsWith('images/img-1'));
      expect(ApiConstants.imageUrl(null), isNull);
      expect(ApiConstants.imageUrl(''), isNull);
    });
  });

  group('ApiException', () {
    test('displayMessage flattens Laravel field errors', () {
      final e = ApiException(
        message: 'Validation failed',
        statusCode: 422,
        errors: {
          'email': ['Email is required'],
          'password': ['Too short'],
        },
      );

      expect(e.fieldError('email'), 'Email is required');
      expect(e.displayMessage, contains('Email is required'));
      expect(e.displayMessage, contains('Too short'));
    });

    test('fromDio maps timeout message', () {
      final e = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: '/books'),
          type: DioExceptionType.connectionTimeout,
        ),
      );
      expect(e.message, contains('timed out'));
    });

    test('fromDio maps connection error message', () {
      final e = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: '/books'),
          type: DioExceptionType.connectionError,
        ),
      );
      expect(e.message, contains('Unable to reach'));
    });

    test('fromDio prefers API message body', () {
      final e = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: '/login'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/login'),
            statusCode: 401,
            data: {'message': 'Invalid credentials'},
          ),
        ),
      );
      expect(e.statusCode, 401);
      expect(e.message, 'Invalid credentials');
    });
  });
}
