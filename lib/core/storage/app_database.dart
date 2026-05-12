import 'package:isar/isar.dart';

/// Isar 数据库包装类，统一对外暴露数据库实例。
class AppDatabase {
  AppDatabase({required Isar isar}) : _isar = isar;

  final Isar _isar;

  /// 获取底层 Isar 实例。
  Isar get isar => _isar;
}
