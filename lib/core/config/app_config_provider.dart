import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_config.dart';

/// 全局配置 Provider，应用启动时由外部注入具体配置。
final appConfigProvider = Provider<AppConfig>(
  (_) => throw UnimplementedError('AppConfig 未初始化'),
);
