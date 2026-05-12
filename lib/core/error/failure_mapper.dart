import '../logging/app_logger.dart';
import 'app_exception.dart';
import 'failure.dart';

/// 异常到 Failure 的转换器，统一落地错误模型。
class FailureMapper {
  FailureMapper._();

  /// 将异常转换为 Failure，保持对外错误结构一致。
  static Failure fromException(Object error, StackTrace stackTrace) {
    if (error is AppException) {
      return _fromAppException(error);
    }

    AppLogger.e(
      'FailureMapper',
      '发生未知异常，已转换为 UnknownFailure: ${error.runtimeType}',
      error: error,
      stackTrace: stackTrace,
    );
    return UnknownFailure(
      message: '发生未知错误，请稍后重试',
      cause: error,
      stackTrace: stackTrace,
    );
  }

  static Failure _fromAppException(AppException e) {
    switch (e) {
      case NetworkException(:final statusCode):
        return NetworkFailure(
          message: e.message,
          cause: e.cause,
          stackTrace: e.stackTrace,
          statusCode: statusCode,
        );
      case UnauthorizedException _:
        return UnauthorizedFailure(
          message: e.message,
          cause: e.cause,
          stackTrace: e.stackTrace,
        );
      case ParseException _:
        return ParseFailure(
          message: e.message,
          cause: e.cause,
          stackTrace: e.stackTrace,
        );
    }
  }
}
