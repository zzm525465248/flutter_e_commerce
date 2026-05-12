import 'dart:io';

import 'package:dio/dio.dart';

import '../../error/app_exception.dart';
import '../../logging/app_logger.dart';

/// 网络错误映射拦截器，将 DioException 转为统一 AppException。
class ErrorMappingInterceptor extends Interceptor {
  /// 拦截错误并映射为可识别异常。
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final mapped = _map(err);
    handler.reject(mapped);
  }

  DioException _map(DioException err) {
    final response = err.response;
    final statusCode = response?.statusCode;

    if (statusCode == 401) {
      AppLogger.w('Network', '收到 401 未授权响应');
      return err.copyWith(
        error: UnauthorizedException(
          '登录已过期，请重新登录',
          cause: err,
          stackTrace: err.stackTrace,
        ),
      );
    }

    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout) {
      return err.copyWith(
        error: NetworkException(
          '网络请求超时，请稍后重试',
          cause: err,
          stackTrace: err.stackTrace,
          statusCode: statusCode,
        ),
      );
    }

    final root = err.error;
    if (root is SocketException) {
      return err.copyWith(
        error: NetworkException(
          '当前网络不可用，请检查网络设置',
          cause: err,
          stackTrace: err.stackTrace,
          statusCode: statusCode,
        ),
      );
    }

    return err.copyWith(
      error: NetworkException(
        '网络请求失败，请稍后重试',
        cause: err,
        stackTrace: err.stackTrace,
        statusCode: statusCode,
      ),
    );
  }
}
