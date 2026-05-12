import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/register_page.dart';
import '../../features/home/presentation/home_shell_page.dart';
import '../../features/me/presentation/profile_page.dart';
import '../logging/app_logger.dart';

/// 路由工厂，集中定义路由表与守卫策略。
class AppRouter {
  AppRouter._();

  /// 创建应用路由，支持守卫与错误兜底页。
  static GoRouter createRouter({
    required bool Function() isLoggedIn,
    required Listenable refreshListenable,
  }) {
    return GoRouter(
      initialLocation: '/',
      debugLogDiagnostics: true,
      refreshListenable: refreshListenable,
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          name: 'home',
          builder: (context, state) => const HomeShellPage(),
        ),
        GoRoute(
          path: '/auth/login',
          name: 'login',
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: '/auth/register',
          name: 'register',
          builder: (context, state) => const RegisterPage(),
        ),
        GoRoute(
          path: '/me/profile',
          name: 'profile',
          builder: (context, state) => const ProfilePage(),
        ),
      ],
      redirect: (context, state) {
        try {
          final loggedIn = isLoggedIn();
          final location = state.matchedLocation;

          final inAuth = location.startsWith('/auth');
          if (!loggedIn && !inAuth) {
            return '/auth/login';
          }
          if (loggedIn && inAuth) {
            return '/';
          }
          return null;
        } catch (e, st) {
          AppLogger.e('Router', '路由重定向计算失败，已放行', error: e, stackTrace: st);
          return null;
        }
      },
      errorBuilder: (context, state) {
        AppLogger.e('Router', '路由解析失败: ${state.uri}');
        return Scaffold(
          appBar: AppBar(title: const Text('页面不存在')),
          body: const Center(child: Text('页面不存在或参数错误')),
        );
      },
    );
  }
}
