import 'package:dio/dio.dart';

import '../../../features/auth/data/auth_token_repository.dart';
import '../../logging/app_logger.dart';

/// Token 注入拦截器，统一给请求头加 Authorization。
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required AuthTokenRepository tokenRepository})
      : _tokenRepository = tokenRepository;

  final AuthTokenRepository _tokenRepository;

  /// 在请求发出前注入认证 Token。
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    () async {
      try {
        final token = await _tokenRepository.getAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = token;
        }
      } catch (e, st) {
        AppLogger.e('AuthInterceptor', '读取 Token 失败，已忽略本次注入', error: e, stackTrace: st);
      } finally {
        handler.next(options);
      }
    }();
  }
}
