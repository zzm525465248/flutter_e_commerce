import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/data/auth_providers.dart';
import '../../../core/logging/app_logger.dart';

/// 我的 Tab 页面，展示登录态入口，并支持跳转个人信息页。
class MePage extends ConsumerWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = Theme.of(context).colorScheme;
    final auth = ref.watch(authControllerProvider);
    final loggedIn = auth.isLoggedIn;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(title: const Text('我的')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5EAF3)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: loggedIn ? () => context.go('/me/profile') : null,
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: color.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.person, color: color.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loggedIn ? '已登录' : '未登录',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF111827),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          loggedIn ? '点击查看个人信息' : '登录后可查看订单、收藏与优惠券',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (loggedIn)
                    const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!loggedIn)
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => context.go('/auth/login'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '去登录',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => context.go('/auth/register'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: color.primary,
                        side: const BorderSide(color: Color(0xFFE5EAF3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        backgroundColor: Colors.white,
                      ),
                      child: const Text(
                        '去注册',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              height: 44,
              child: OutlinedButton(
                onPressed: () async {
                  try {
                    await ref.read(authControllerProvider).logout();
                    if (context.mounted) {
                      context.go('/auth/login');
                    }
                  } catch (e, st) {
                    AppLogger.e('MePage', '退出登录失败', error: e, stackTrace: st);
                  }
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFEF4444),
                  side: const BorderSide(color: Color(0xFFE5EAF3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  backgroundColor: Colors.white,
                ),
                child: const Text(
                  '退出登录',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5EAF3)),
            ),
            child: Column(
              children: const [
                _MeItem(title: '我的订单', icon: Icons.receipt_long_outlined),
                _MeDivider(),
                _MeItem(title: '收货地址', icon: Icons.location_on_outlined),
                _MeDivider(),
                _MeItem(title: '优惠券', icon: Icons.confirmation_number_outlined),
                _MeDivider(),
                _MeItem(title: '设置', icon: Icons.settings_outlined),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 我的页面功能入口项（仅 UI）。
class _MeItem extends StatelessWidget {
  const _MeItem({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {},
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: color.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

/// 我的页面分割线（仅 UI）。
class _MeDivider extends StatelessWidget {
  const _MeDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, color: Color(0xFFE5EAF3));
  }
}
