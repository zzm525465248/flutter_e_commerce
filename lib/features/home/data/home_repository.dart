import '../../../core/error/app_exception.dart';
import '../../../core/error/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import 'home_models.dart';

/// 首页数据仓库，负责对接首页相关接口并做数据解析。
class HomeRepository {
  HomeRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  static const _tag = 'HomeRepository';

  final ApiClient _apiClient;

  /// 获取轮播图列表（/app/info/banner/list）。
  Future<Result<List<HomeBanner>>> fetchBanners() async {
    return _apiClient.post<List<HomeBanner>>(
      '/app/info/banner/list',
      decoder: (json) {
        final map = _expectMap(json, '轮播图接口返回格式异常');
        final code = map['code'];
        if (code != 1000) {
          final message = map['message']?.toString() ?? '获取轮播图失败';
          throw ParseException(message);
        }

        final data = map['data'];
        if (data is! List) {
          throw ParseException('轮播图数据解析失败');
        }

        final banners = <HomeBanner>[];
        for (final item in data) {
          if (item is Map<String, dynamic>) {
            final banner = HomeBanner.fromJson(item);
            if (banner.pic.isNotEmpty) {
              banners.add(banner);
            }
          }
        }
        AppLogger.i(_tag, '获取轮播图成功，数量=${banners.length}');
        return banners;
      },
    );
  }

  /// 获取首页聚合数据（/app/page/home）。
  Future<Result<HomePageData>> fetchHome() async {
    return _apiClient.get<HomePageData>(
      '/app/page/home',
      decoder: (json) {
        final map = _expectMap(json, '首页接口返回格式异常');
        final code = map['code'];
        if (code != 1000) {
          final message = map['message']?.toString() ?? '获取首页数据失败';
          throw ParseException(message);
        }

        final data = map['data'];
        if (data is! Map<String, dynamic>) {
          throw ParseException('首页数据解析失败');
        }

        List<T> parseList<T>(
          Object? raw,
          T Function(Map<String, dynamic>) fromJson,
        ) {
          if (raw is! List) return const [];
          final list = <T>[];
          for (final item in raw) {
            if (item is Map<String, dynamic>) {
              list.add(fromJson(item));
            }
          }
          return list;
        }

        final banners = parseList<HomeBanner>(data['banner'], HomeBanner.fromJson)
            .where((e) => e.pic.isNotEmpty)
            .toList();
        final coupons = parseList<HomeCoupon>(data['coupon'], HomeCoupon.fromJson);
        final categories =
            parseList<HomeCategory>(data['category'], HomeCategory.fromJson);
        final flashSale =
            parseList<HomeGoods>(data['flashSale'], HomeGoods.fromJson);
        final goods = parseList<HomeGoods>(data['goods'], HomeGoods.fromJson);
        final recommend =
            parseList<HomeGoods>(data['recommend'], HomeGoods.fromJson);

        AppLogger.i(
          _tag,
          '获取首页数据成功：banner=${banners.length} coupon=${coupons.length} category=${categories.length} goods=${goods.length}',
        );

        return HomePageData(
          banners: banners,
          coupons: coupons,
          categories: categories,
          flashSale: flashSale,
          goods: goods,
          recommend: recommend,
        );
      },
    );
  }

  Map<String, dynamic> _expectMap(Object? json, String message) {
    if (json is Map<String, dynamic>) return json;
    AppLogger.w(_tag, message);
    throw ParseException(message);
  }
}

