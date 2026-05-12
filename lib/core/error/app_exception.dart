/// 应用异常基类，用于统一异常结构与携带堆栈信息。
sealed class AppException implements Exception {
  const AppException(this.message, {this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;
}

/// 网络异常，包含可选 HTTP 状态码。
class NetworkException extends AppException {
  const NetworkException(
    super.message, {
    super.cause,
    super.stackTrace,
    this.statusCode,
  });

  final int? statusCode;
}

/// 解析异常，例如 JSON 解析失败。
class ParseException extends AppException {
  const ParseException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}

/// 未授权异常，用于登录态失效等场景。
class UnauthorizedException extends AppException {
  const UnauthorizedException(
    super.message, {
    super.cause,
    super.stackTrace,
  });
}
