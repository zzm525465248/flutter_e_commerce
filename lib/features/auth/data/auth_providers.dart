import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_controller.dart';

/// 登录态 Provider，启动时由外部装配并注入，供路由守卫与页面读取。
final authControllerProvider = ChangeNotifierProvider<AuthController>(
  (_) => throw UnimplementedError('AuthController 未初始化'),
);

