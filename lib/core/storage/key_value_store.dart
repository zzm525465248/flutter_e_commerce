/// KV 存储抽象接口，屏蔽具体实现细节。
abstract interface class KeyValueStore {
  /// 写入字符串。
  Future<void> writeString(String key, String value);
  /// 读取字符串。
  Future<String?> readString(String key);
  /// 写入布尔值。
  Future<void> writeBool(String key, bool value);
  /// 读取布尔值。
  Future<bool?> readBool(String key);
  /// 删除指定键。
  Future<void> delete(String key);
  /// 清空全部键值。
  Future<void> clear();
}
