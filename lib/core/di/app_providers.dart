import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:mmkv/mmkv.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/auth/data/auth_token_repository.dart';
import '../../features/auth/data/auth_controller.dart';
import '../../features/auth/data/auth_providers.dart';
import '../config/app_config.dart';
import '../config/app_config_provider.dart';
import '../logging/app_logger.dart';
import '../network/api_client.dart';
import '../network/dio_providers.dart';
import '../storage/app_database.dart';
import '../storage/key_value_store.dart';
import '../storage/mmkv_store.dart';

/// KV 存储 Provider，用于注入具体 KeyValueStore 实现。
final keyValueStoreProvider = Provider<KeyValueStore>((ref) {
  throw UnimplementedError('KeyValueStore 未初始化');
});

/// 数据库 Provider，用于注入 Isar 数据库包装实例。
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('AppDatabase 未初始化');
});

/// 网络 API 客户端 Provider，统一对外提供请求入口。
final apiClientProvider = Provider<ApiClient>((ref) {
  final dio = ref.watch(dioProvider);
  return ApiClient(dio: dio);
});

/// 启动期基础设施装配：初始化 MMKV、Isar，并覆盖 Provider。
Future<ProviderContainer> bootstrapContainer({
  required AppConfig appConfig,
  required String mmkvCryptKey,
  required List<CollectionSchema<dynamic>> isarSchemas,
}) async {
  try {
    final dir = await getApplicationDocumentsDirectory();

    final rootDir = await MMKV.initialize();
    AppLogger.i('Bootstrap', 'MMKV 初始化成功，rootDir=$rootDir');

    final mmkv = MMKV.defaultMMKV(cryptKey: mmkvCryptKey);
    final kvStore = MmkvStore(mmkv: mmkv);

    AppDatabase? database;
    if (isarSchemas.isEmpty) {
      AppLogger.w('Bootstrap', '未配置任何 Isar Collection，已跳过数据库初始化');
    } else {
      final isar = await Isar.open(
        isarSchemas,
        directory: dir.path,
        name: 'app',
      );
      database = AppDatabase(isar: isar);
    }

    final tokenRepo = AuthTokenRepository(store: kvStore);
    final authController = AuthController(tokenRepository: tokenRepo);
    await authController.loadFromStorage();

    return ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(appConfig),
        keyValueStoreProvider.overrideWithValue(kvStore),
        if (database != null) appDatabaseProvider.overrideWithValue(database),
        authTokenRepositoryProvider.overrideWithValue(tokenRepo),
        authControllerProvider.overrideWith((ref) => authController),
      ],
    );
  } catch (e, st) {
    AppLogger.e('Bootstrap', '基础设施初始化失败', error: e, stackTrace: st);
    rethrow;
  }
}
