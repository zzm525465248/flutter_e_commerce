import 'failure.dart';

/// 统一结果模型，用于封装成功与失败分支。
sealed class Result<T> {
  const Result();

  /// 匹配结果分支，避免外部强制类型判断。
  R when<R>({
    required R Function(T data) success,
    required R Function(Failure failure) failure,
  });
}

/// 成功结果，携带具体数据。
class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;

  @override
  R when<R>({
    required R Function(T data) success,
    required R Function(Failure failure) failure,
  }) {
    return success(data);
  }
}

/// 失败结果，携带统一 Failure。
class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  final Failure failure;

  @override
  R when<R>({
    required R Function(T data) success,
    required R Function(Failure failure) failure,
  }) {
    return failure(this.failure);
  }
}
