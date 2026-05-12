import 'package:dio/dio.dart';

import '../error/app_exception.dart';
import '../error/failure_mapper.dart';
import '../error/result.dart';
import '../logging/app_logger.dart';

/// 统一网络请求封装，返回标准 Result。
class ApiClient {
  ApiClient({required Dio dio}) : _dio = dio;

  final Dio _dio;

  /// GET 请求封装，失败时返回 FailureResult。
  Future<Result<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic json) decoder,
  }) async {
    try {
      final res = await _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
      );
      final data = decoder(res.data);
      return Success<T>(data);
    } catch (e, st) {
      AppLogger.e('ApiClient', 'GET 请求失败: $path', error: e, stackTrace: st);
      final failure = FailureMapper.fromException(_normalizeError(e, st), st);
      return FailureResult<T>(failure);
    }
  }

  /// POST 请求封装，失败时返回 FailureResult。
  Future<Result<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic json) decoder,
  }) async {
    try {
      final res = await _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      final decoded = decoder(res.data);
      return Success<T>(decoded);
    } catch (e, st) {
      AppLogger.e('ApiClient', 'POST 请求失败: $path', error: e, stackTrace: st);
      final failure = FailureMapper.fromException(_normalizeError(e, st), st);
      return FailureResult<T>(failure);
    }
  }

  /// 将 DioException 中的内部异常提取出来，确保 Failure 映射准确。
  Object _normalizeError(Object error, StackTrace stackTrace) {
    if (error is DioException) {
      final mapped = error.error;
      if (mapped is AppException) {
        return mapped;
      }
    }
    return error;
  }
}
