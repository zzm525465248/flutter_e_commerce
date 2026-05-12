import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config_provider.dart';
import '../logging/app_logger.dart';
import '../../features/auth/data/auth_token_repository.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/error_mapping_interceptor.dart';

/// Dio Provider，统一注入基础配置与拦截器。
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenRepo = ref.watch(authTokenRepositoryProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      headers: <String, dynamic>{
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.addAll([
    AuthInterceptor(tokenRepository: tokenRepo),
    ErrorMappingInterceptor(),
    LogInterceptor(
      request: true,
      requestHeader: false,
      requestBody: false,
      responseHeader: false,
      responseBody: false,
      error: true,
      logPrint: (Object object) {
        AppLogger.d('Dio', object.toString());
      },
    ),
  ]);

  return dio;
});

/// Token 仓库 Provider，启动时由外部装配。
final authTokenRepositoryProvider = Provider<AuthTokenRepository>((ref) {
  throw UnimplementedError('AuthTokenRepository 未初始化');
});
