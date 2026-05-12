import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/app_providers.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import 'home_models.dart';
import 'home_repository.dart';

/// 首页仓库 Provider，用于注入首页数据请求实现。
final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return HomeRepository(apiClient: apiClient);
});

/// 首页数据 Provider，负责聚合首页接口与轮播图接口数据。
final homePageProvider = FutureProvider<HomePageData>((ref) async {
  const tag = 'HomePageProvider';
  final repo = ref.watch(homeRepositoryProvider);

  try {
    final results = await Future.wait<Result<dynamic>>([
      repo.fetchHome(),
      repo.fetchBanners(),
    ]);

    final homeRes = results[0] as Result<HomePageData>;
    final bannersRes = results[1] as Result<List<HomeBanner>>;

    final homeData = homeRes.when(
      success: (data) => data,
      failure: (f) => throw Exception(f.message),
    );

    final banners = bannersRes.when(
      success: (data) => data,
      failure: (f) {
        AppLogger.w(tag, '轮播图接口失败，已回退使用首页内置 banner: ${f.message}');
        return homeData.banners;
      },
    );

    return HomePageData(
      banners: banners,
      coupons: homeData.coupons,
      categories: homeData.categories,
      flashSale: homeData.flashSale,
      goods: homeData.goods,
      recommend: homeData.recommend,
    );
  } catch (e, st) {
    AppLogger.e(tag, '加载首页数据失败', error: e, stackTrace: st);
    rethrow;
  }
});
