import 'package:mmkv/mmkv.dart';

import '../logging/app_logger.dart';
import 'key_value_store.dart';

/// MMKV 的 KV 存储实现，统一封装异常处理与日志。
class MmkvStore implements KeyValueStore {
  MmkvStore({required MMKV mmkv}) : _mmkv = mmkv;

  final MMKV _mmkv;

  /// 写入字符串。
  @override
  Future<void> writeString(String key, String value) async {
    try {
      _mmkv.encodeString(key, value);
    } catch (e, st) {
      AppLogger.e('MmkvStore', '写入字符串失败: $key', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// 读取字符串。
  @override
  Future<String?> readString(String key) async {
    try {
      return _mmkv.decodeString(key);
    } catch (e, st) {
      AppLogger.e('MmkvStore', '读取字符串失败: $key', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// 写入布尔值。
  @override
  Future<void> writeBool(String key, bool value) async {
    try {
      _mmkv.encodeBool(key, value);
    } catch (e, st) {
      AppLogger.e('MmkvStore', '写入布尔值失败: $key', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// 读取布尔值。
  @override
  Future<bool?> readBool(String key) async {
    try {
      return _mmkv.decodeBool(key);
    } catch (e, st) {
      AppLogger.e('MmkvStore', '读取布尔值失败: $key', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// 删除指定键。
  @override
  Future<void> delete(String key) async {
    try {
      _mmkv.removeValue(key);
    } catch (e, st) {
      AppLogger.e('MmkvStore', '删除键失败: $key', error: e, stackTrace: st);
      rethrow;
    }
  }

  /// 清空全部键值。
  @override
  Future<void> clear() async {
    try {
      _mmkv.clearAll();
    } catch (e, st) {
      AppLogger.e('MmkvStore', '清空存储失败', error: e, stackTrace: st);
      rethrow;
    }
  }
}
