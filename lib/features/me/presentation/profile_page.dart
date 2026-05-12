import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/logging/app_logger.dart';
import '../../../core/network/dio_providers.dart';

/// 个人信息页面，用于展示与编辑用户资料（昵称、性别等）。
///
/// - GET /app/user/info/person：获取个人信息
/// - POST /app/user/info/updatePerson：更新个人信息
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  static const _tag = 'ProfilePage';

  final _nickController = TextEditingController();
  final _phoneController = TextEditingController();

  int _gender = 0;
  String? _avatarUrl;
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nickController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() => _loading = true);

    try {
      AppLogger.i(_tag, '开始获取个人信息');
      final dio = ref.read(dioProvider);
      final res = await dio.get<dynamic>('/app/user/info/person');

      final json = res.data;
      final code = (json is Map) ? json['code'] : null;
      final message = (json is Map ? json['message']?.toString() : null) ?? '';
      if (code != 1000) {
        AppLogger.w(_tag, '获取个人信息失败: $message');
        _showToast(message.isEmpty ? '获取个人信息失败' : message);
        return;
      }

      final data = (json is Map) ? json['data'] : null;
      if (data is! Map) {
        AppLogger.w(_tag, '个人信息返回数据不完整');
        _showToast('个人信息数据异常');
        return;
      }

      setState(() {
        _nickController.text = data['nickName']?.toString() ?? '';
        _phoneController.text = data['phone']?.toString() ?? '';
        _gender = (data['gender'] is int) ? (data['gender'] as int) : 0;
        _avatarUrl = data['avatarUrl']?.toString();
      });
      AppLogger.i(_tag, '获取个人信息成功');
    } on DioException catch (e, st) {
      AppLogger.e(_tag, '获取个人信息网络异常', error: e, stackTrace: st);
      _showToast('网络异常，请稍后重试');
    } catch (e, st) {
      AppLogger.e(_tag, '获取个人信息异常', error: e, stackTrace: st);
      _showToast('获取失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;

    final nickname = _nickController.text.trim();
    if (nickname.isEmpty) {
      _showToast('请输入昵称');
      return;
    }

    setState(() => _saving = true);
    try {
      AppLogger.i(_tag, '开始更新个人信息');
      final dio = ref.read(dioProvider);
      final res = await dio.post<dynamic>(
        '/app/user/info/updatePerson',
        data: {
          'nickName': nickname,
          'gender': _gender,
          'avatarUrl': _avatarUrl,
        },
      );

      final json = res.data;
      final code = (json is Map) ? json['code'] : null;
      final message = (json is Map ? json['message']?.toString() : null) ?? '';
      if (code != 1000) {
        AppLogger.w(_tag, '更新个人信息失败: $message');
        _showToast(message.isEmpty ? '保存失败，请稍后重试' : message);
        return;
      }

      AppLogger.i(_tag, '更新个人信息成功');
      _showToast('保存成功');
      if (mounted) Navigator.of(context).maybePop();
    } on DioException catch (e, st) {
      AppLogger.e(_tag, '更新个人信息网络异常', error: e, stackTrace: st);
      _showToast('网络异常，请稍后重试');
    } catch (e, st) {
      AppLogger.e(_tag, '更新个人信息异常', error: e, stackTrace: st);
      _showToast('保存失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        title: const Text('个人信息'),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: Text(
              _saving ? '保存中' : '保存',
              style: TextStyle(
                color: _saving ? const Color(0xFF94A3B8) : color.primary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  _ProfileHeader(
                    nickName: _nickController.text.trim().isEmpty
                        ? '未设置昵称'
                        : _nickController.text.trim(),
                    phone: _phoneController.text.trim().isEmpty
                        ? '未绑定手机号'
                        : _phoneController.text.trim(),
                    avatarUrl: _avatarUrl,
                    onTap: () {
                      AppLogger.i(_tag, '点击头像（暂不支持上传头像）');
                      _showToast('暂不支持上传头像');
                    },
                  ),
                  const SizedBox(height: 12),
                  _Card(
                    child: Column(
                      children: [
                        _FieldRow(
                          label: '昵称',
                          child: TextField(
                            controller: _nickController,
                            decoration: const InputDecoration(
                              hintText: '请输入昵称',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const _DividerLine(),
                        _FieldRow(
                          label: '手机号',
                          child: TextField(
                            controller: _phoneController,
                            enabled: false,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        const _DividerLine(),
                        _FieldRow(
                          label: '性别',
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<int>(
                              value: _gender,
                              onChanged: (v) {
                                if (v == null) return;
                                setState(() => _gender = v);
                              },
                              items: const [
                                DropdownMenuItem(value: 0, child: Text('未知')),
                                DropdownMenuItem(value: 1, child: Text('男')),
                                DropdownMenuItem(value: 2, child: Text('女')),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '提示：updatePerson 接口文档未明确请求字段，当前按常用字段提交 nickName/gender/avatarUrl。',
                    style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.nickName,
    required this.phone,
    required this.avatarUrl,
    required this.onTap,
  });

  final String nickName;
  final String phone;
  final String? avatarUrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE5EAF3)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Icon(Icons.person, color: color.primary, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nickName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    phone,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF94A3B8)),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5EAF3)),
      ),
      child: child,
    );
  }
}

class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _DividerLine extends StatelessWidget {
  const _DividerLine();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, color: Color(0xFFE5EAF3));
  }
}

