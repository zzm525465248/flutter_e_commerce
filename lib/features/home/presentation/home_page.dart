import 'package:flutter/material.dart';

/// 首页旧占位页（已被 HomeShellPage/HomeTabPage 替代），保留用于兼容引用。
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
