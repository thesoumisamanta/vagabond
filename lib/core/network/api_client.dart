import 'package:dio/dio.dart';
import 'package:vagabond/core/services/storage_service.dart';

class ApiClient {
  final Dio dio;
  final StorageService storageService;

  ApiClient({required this.dio, required this.storageService});

  Future<Options> _injectToken(Options? options) async {
    final opts = options ?? Options();
    opts.headers ??= {};
    final token = await storageService.getAccessToken();
    if (token != null && token.isNotEmpty) {
      opts.headers!['Authorization'] = 'Bearer $token';
    }
    return opts;
  }

  Future<Response<T>> _execute<T>(
    Options? options,
    Future<Response<T>> Function(Options opts) request,
  ) async {
    try {
      final opts = await _injectToken(options);
      return await request(opts);
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (_) {
      throw Exception('An unexpected error occurred');
    }
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onReceiveProgress,
  }) {
    return _execute(
      options,
      (opts) => dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: opts,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      ),
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) {
    return _execute(
      options,
      (opts) => dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: opts,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      ),
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    void Function(int, int)? onSendProgress,
    void Function(int, int)? onReceiveProgress,
  }) {
    return _execute(
      options,
      (opts) => dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: opts,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      ),
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _execute(
      options,
      (opts) => dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: opts,
        cancelToken: cancelToken,
      ),
    );
  }

  Exception _handleDioError(DioException e) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final serverMessage = data['message'];
      if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        return Exception(serverMessage);
      }
    }

    return Exception(_mapDioExceptionMessage(e));
  }

  String _mapDioExceptionMessage(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
        return 'Connection timed out. Please check your internet connection and try again.';
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'The server is taking too long to respond. Please try again.';
      case DioExceptionType.connectionError:
        return 'Unable to connect to the server. Please check your internet connection.';
      case DioExceptionType.badCertificate:
        return 'Unable to establish a secure connection. Please try again.';
      case DioExceptionType.cancel:
        return 'Request was cancelled.';
      case DioExceptionType.badResponse:
        return _mapStatusCodeMessage(e.response?.statusCode);
      case DioExceptionType.unknown:
        return 'Network error occurred. Please check your connection and try again.';
    }
  }

  String _mapStatusCodeMessage(int? statusCode) {
    switch (statusCode) {
      case 400:
        return 'Invalid request. Please check your input and try again.';
      case 401:
        return 'Your session has expired. Please log in again.';
      case 403:
        return 'You do not have permission to perform this action.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'A conflict occurred. Please try again.';
      case 422:
        return 'Please check your input and try again.';
      case 429:
        return 'Too many requests. Please wait a moment and try again.';
      default:
        if (statusCode != null && statusCode >= 500) {
          return 'Server error. Please try again later.';
        }
        return 'Something went wrong. Please try again.';
    }
  }
}
