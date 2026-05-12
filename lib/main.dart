import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/di/app_providers.dart';
import 'core/logging/app_logger.dart';
import 'core/router/app_router.dart';
import 'features/auth/data/auth_providers.dart';

/// 应用入口，负责初始化与全局异常捕获。
void main() {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (details) {
        AppLogger.e(
          'FlutterError',
          '捕获到 Flutter 框架异常: ${details.exceptionAsString()}',
          error: details.exception,
          stackTrace: details.stack,
        );
      };

      try {
        final container = await bootstrapContainer(
          appConfig: const AppConfig(
            flavor: AppFlavor.dev,
            apiBaseUrl: 'https://mall.dusksnow.top',
          ),
          mmkvCryptKey: 'CHANGE_ME',
          isarSchemas: const [],
        );

        runApp(
          UncontrolledProviderScope(
            container: container,
            child: const MyApp(),
          ),
        );
      } catch (e, st) {
        AppLogger.e('Bootstrap', '应用启动初始化失败，已展示错误页', error: e, stackTrace: st);
        runApp(BootstrapFailedApp(error: e));
      }
    },
    (error, stackTrace) {
      AppLogger.e('Zone', '捕获到未处理异常', error: error, stackTrace: stackTrace);
    },
  );
}

/// 启动初始化失败时的兜底界面，避免出现白屏且便于定位问题。
class BootstrapFailedApp extends StatelessWidget {
  const BootstrapFailedApp({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Text('启动失败: $error'),
        ),
      ),
    );
  }
}

/// 应用根组件，挂载主题与路由。
class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  late final router = () {
    final auth = ref.read(authControllerProvider);
    return AppRouter.createRouter(
      isLoggedIn: () => auth.isLoggedIn,
      refreshListenable: auth,
    );
  }();

  @override
  Widget build(BuildContext context) {
    const seedBlue = Color(0xFF2563EB);

    return MaterialApp.router(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedBlue,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F8FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF111827),
          elevation: 0,
          centerTitle: true,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: seedBlue,
          unselectedItemColor: Color(0xFF64748B),
          selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      routerConfig: router,
    );
  }
}
