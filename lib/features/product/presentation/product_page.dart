import 'package:flutter/material.dart';

/// 商品 Tab 占位页，后续承载商品列表/筛选/搜索等能力。
class ProductPage extends StatelessWidget {
  const ProductPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('商品'),
      ),
    );
  }
}

