/// 应用运行环境枚举，用于区分不同后端与配置。
enum AppFlavor { dev, stg, prod }

/// 应用基础配置，集中承载环境与基础域名等信息。
class AppConfig {
  const AppConfig({
    required this.flavor,
    required this.apiBaseUrl,
  });

  final AppFlavor flavor;
  final String apiBaseUrl;
}
