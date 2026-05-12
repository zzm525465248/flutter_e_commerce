import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// 统一日志门面，输出中文日志并按等级控制发布模式输出。
class AppLogger {
  AppLogger._();

  /// 详细日志，用于开发期排查。
  static void v(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      tag,
      message,
      level: 0,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// 调试日志，用于开发期定位问题。
  static void d(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      tag,
      message,
      level: 500,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// 业务关键日志，便于跟踪关键流程。
  static void i(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      tag,
      message,
      level: 800,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// 警告日志，提示潜在问题。
  static void w(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      tag,
      message,
      level: 900,
      error: error,
      stackTrace: stackTrace,
    );
  }

  /// 错误日志，记录异常与堆栈。
  static void e(
    String tag,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log(
      tag,
      message,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }

  static void _log(
    String tag,
    String message, {
    required int level,
    Object? error,
    StackTrace? stackTrace,
  }) {
    final text = '[$tag] $message';

    if (kReleaseMode && level < 900) {
      return;
    }

    developer.log(
      text,
      level: level,
      error: error,
      stackTrace: stackTrace,
      name: 'AppLogger',
    );
  }
}
