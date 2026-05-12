import 'package:flutter/foundation.dart';

import '../../../core/logging/app_logger.dart';
import 'auth_token_repository.dart';

/// 登录态控制器，负责维护内存中的 token 状态，并将 token 持久化到本地存储。
class AuthController extends ChangeNotifier {
  AuthController({required AuthTokenRepository tokenRepository})
      : _tokenRepository = tokenRepository;

  static const _tag = 'AuthController';

  final AuthTokenRepository _tokenRepository;

  String? _accessToken;
  String? _refreshToken;

  String? get accessToken => _accessToken;

  String? get refreshToken => _refreshToken;

  bool get isLoggedIn => (_accessToken?.isNotEmpty ?? false);

  /// 从本地加载 token，用于应用启动时恢复登录态。
  Future<void> loadFromStorage() async {
    try {
      final token = await _tokenRepository.getAccessToken();
      final refresh = await _tokenRepository.getRefreshToken();
      _accessToken = token;
      _refreshToken = refresh;
      notifyListeners();
      AppLogger.i(_tag, '登录态初始化完成：${isLoggedIn ? "已登录" : "未登录"}');
    } catch (e, st) {
      AppLogger.e(_tag, '读取本地 token 失败', error: e, stackTrace: st);
      _accessToken = null;
      _refreshToken = null;
      notifyListeners();
    }
  }

  /// 保存 token 并更新登录态。
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    try {
      await _tokenRepository.saveAccessToken(accessToken);
      if (refreshToken != null) {
        await _tokenRepository.saveRefreshToken(refreshToken);
      }
      _accessToken = accessToken;
      _refreshToken = refreshToken ?? _refreshToken;
      notifyListeners();
      AppLogger.i(_tag, 'token 已保存并更新登录态');
    } catch (e, st) {
      AppLogger.e(_tag, '保存 token 失败', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// 清理 token 并更新登录态。
  Future<void> logout() async {
    try {
      await _tokenRepository.clear();
      _accessToken = null;
      _refreshToken = null;
      notifyListeners();
      AppLogger.i(_tag, '已清理 token 并退出登录');
    } catch (e, st) {
      AppLogger.e(_tag, '清理 token 失败', error: e, stackTrace: st);
      rethrow;
    }
  }
}
