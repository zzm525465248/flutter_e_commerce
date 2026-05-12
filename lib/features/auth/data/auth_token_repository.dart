import '../../../core/storage/app_kv_keys.dart';
import '../../../core/storage/key_value_store.dart';

/// 认证 Token 仓库，统一读写登录态相关 KV。
class AuthTokenRepository {
  AuthTokenRepository({required KeyValueStore store}) : _store = store;

  final KeyValueStore _store;

  /// 获取访问 Token。
  Future<String?> getAccessToken() => _store.readString(AppKvKeys.accessToken);

  /// 保存访问 Token。
  Future<void> saveAccessToken(String token) =>
      _store.writeString(AppKvKeys.accessToken, token);

  /// 获取刷新 Token。
  Future<String?> getRefreshToken() =>
      _store.readString(AppKvKeys.refreshToken);

  /// 保存刷新 Token。
  Future<void> saveRefreshToken(String token) =>
      _store.writeString(AppKvKeys.refreshToken, token);

  /// 清理所有认证相关 Token。
  Future<void> clear() async {
    await _store.delete(AppKvKeys.accessToken);
    await _store.delete(AppKvKeys.refreshToken);
  }
}
