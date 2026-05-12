/// 业务失败基类，作为对外统一错误模型。
sealed class Failure {
  const Failure({required this.message, this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;
}

/// 网络失败，对应网络异常或 HTTP 错误。
class NetworkFailure extends Failure {
  const NetworkFailure({
    required super.message,
    super.cause,
    super.stackTrace,
    this.statusCode,
  });

  final int? statusCode;
}

/// 未授权失败，通常对应登录失效。
class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    required super.message,
    super.cause,
    super.stackTrace,
  });
}

/// 解析失败，通常对应数据模型解析错误。
class ParseFailure extends Failure {
  const ParseFailure({
    required super.message,
    super.cause,
    super.stackTrace,
  });
}

/// 未知失败，兜底所有未识别异常。
class UnknownFailure extends Failure {
  const UnknownFailure({
    required super.message,
    super.cause,
    super.stackTrace,
  });
}
