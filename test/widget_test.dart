import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flutter_e_commerce/main.dart';
import 'package:flutter_e_commerce/core/storage/key_value_store.dart';
import 'package:flutter_e_commerce/core/error/result.dart';
import 'package:dio/dio.dart';
import 'package:flutter_e_commerce/core/network/api_client.dart';
import 'package:flutter_e_commerce/features/auth/data/auth_controller.dart';
import 'package:flutter_e_commerce/features/auth/data/auth_providers.dart';
import 'package:flutter_e_commerce/features/auth/data/auth_token_repository.dart';
import 'package:flutter_e_commerce/features/home/data/home_models.dart';
import 'package:flutter_e_commerce/features/home/data/home_providers.dart';
import 'package:flutter_e_commerce/features/home/data/home_repository.dart';

void main() {
  testWidgets('App 启动基础渲染', (WidgetTester tester) async {
    final store = _MemoryStore();
    final repo = AuthTokenRepository(store: store);
    final controller = AuthController(tokenRepository: repo);
    await controller.saveTokens(accessToken: 'test_token');

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith((ref) => controller),
          homeRepositoryProvider.overrideWithValue(_FakeHomeRepository()),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('优惠券'), findsOneWidget);
  });
}

class _MemoryStore implements KeyValueStore {
  final Map<String, Object> _data = {};

  @override
  Future<void> clear() async {
    _data.clear();
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }

  @override
  Future<bool?> readBool(String key) async {
    final v = _data[key];
    return v is bool ? v : null;
  }

  @override
  Future<String?> readString(String key) async {
    final v = _data[key];
    return v is String ? v : null;
  }

  @override
  Future<void> writeBool(String key, bool value) async {
    _data[key] = value;
  }

  @override
  Future<void> writeString(String key, String value) async {
    _data[key] = value;
  }
}

class _FakeHomeRepository extends HomeRepository {
  _FakeHomeRepository() : super(apiClient: ApiClient(dio: Dio()));

  @override
  Future<Result<List<HomeBanner>>> fetchBanners() async {
    return const Success<List<HomeBanner>>(
      [
        HomeBanner(
          id: 1,
          pic: 'https://example.com/banner.png',
          path: null,
          description: null,
          status: 1,
          sortNum: 0,
        ),
      ],
    );
  }

  @override
  Future<Result<HomePageData>> fetchHome() async {
    return Success<HomePageData>(
      HomePageData(
        banners: const [],
        coupons: const [
          HomeCoupon(
            id: 1,
            title: '新人券',
            description: '测试数据',
            type: 0,
            amount: 10,
            totalNum: 100,
            receivedNum: 0,
            startTime: '',
            endTime: '',
            status: 1,
            condition: HomeCouponCondition(fullAmount: 100),
          ),
        ],
        categories: const [],
        flashSale: const [],
        goods: const [],
        recommend: const [],
      ),
    );
  }
}
