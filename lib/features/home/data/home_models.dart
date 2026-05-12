// 首页数据模型集合，用于承载首页接口返回的结构化数据。
//
// 说明：
// - 当前以轻量手写解析为主，便于快速对接接口与迭代 UI
// - 后续稳定后可切换为 freezed + json_serializable 生成模型

class HomeBanner {
  /// 轮播图实体。
  const HomeBanner({
    required this.id,
    required this.pic,
    required this.path,
    required this.description,
    required this.status,
    required this.sortNum,
  });

  final int id;
  final String pic;
  final String? path;
  final String? description;
  final int status;
  final int sortNum;

  static HomeBanner fromJson(Map<String, dynamic> json) {
    return HomeBanner(
      id: (json['id'] as num?)?.toInt() ?? 0,
      pic: json['pic']?.toString() ?? '',
      path: json['path']?.toString(),
      description: json['description']?.toString(),
      status: (json['status'] as num?)?.toInt() ?? 0,
      sortNum: (json['sortNum'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomeCouponCondition {
  /// 优惠券使用条件实体。
  const HomeCouponCondition({required this.fullAmount});

  final int fullAmount;

  static HomeCouponCondition fromJson(Map<String, dynamic> json) {
    return HomeCouponCondition(
      fullAmount: (json['fullAmount'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomeCoupon {
  /// 首页优惠券实体。
  const HomeCoupon({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.amount,
    required this.totalNum,
    required this.receivedNum,
    required this.startTime,
    required this.endTime,
    required this.status,
    required this.condition,
  });

  final int id;
  final String title;
  final String description;
  final int type;
  final int amount;
  final int totalNum;
  final int receivedNum;
  final String startTime;
  final String endTime;
  final int status;
  final HomeCouponCondition? condition;

  static HomeCoupon fromJson(Map<String, dynamic> json) {
    return HomeCoupon(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      type: (json['type'] as num?)?.toInt() ?? 0,
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      totalNum: (json['num'] as num?)?.toInt() ?? 0,
      receivedNum: (json['receivedNum'] as num?)?.toInt() ?? 0,
      startTime: json['startTime']?.toString() ?? '',
      endTime: json['endTime']?.toString() ?? '',
      status: (json['status'] as num?)?.toInt() ?? 0,
      condition: json['condition'] is Map<String, dynamic>
          ? HomeCouponCondition.fromJson(
              json['condition'] as Map<String, dynamic>,
            )
          : null,
    );
  }
}

class HomeCategory {
  /// 首页分类实体。
  const HomeCategory({
    required this.id,
    required this.name,
    required this.parentId,
    required this.sortNum,
    required this.pic,
    required this.status,
  });

  final int id;
  final String name;
  final int? parentId;
  final int sortNum;
  final String pic;
  final int status;

  static HomeCategory fromJson(Map<String, dynamic> json) {
    return HomeCategory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      parentId: (json['parentId'] as num?)?.toInt(),
      sortNum: (json['sortNum'] as num?)?.toInt() ?? 0,
      pic: json['pic']?.toString() ?? '',
      status: (json['status'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomeGoods {
  /// 首页商品实体（包含普通商品/推荐/秒杀等）。
  const HomeGoods({
    required this.id,
    required this.typeId,
    required this.title,
    required this.subTitle,
    required this.mainPic,
    required this.price,
    required this.sold,
    required this.recommend,
    required this.featured,
    required this.status,
    required this.sortNum,
  });

  final int id;
  final int typeId;
  final String title;
  final String subTitle;
  final String mainPic;
  final int price;
  final int sold;
  final bool recommend;
  final bool featured;
  final int status;
  final int sortNum;

  static HomeGoods fromJson(Map<String, dynamic> json) {
    return HomeGoods(
      id: (json['id'] as num?)?.toInt() ?? 0,
      typeId: (json['typeId'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      subTitle: json['subTitle']?.toString() ?? '',
      mainPic: json['mainPic']?.toString() ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      sold: (json['sold'] as num?)?.toInt() ?? 0,
      recommend: json['recommend'] == true,
      featured: json['featured'] == true,
      status: (json['status'] as num?)?.toInt() ?? 0,
      sortNum: (json['sortNum'] as num?)?.toInt() ?? 0,
    );
  }
}

class HomePageData {
  /// 首页聚合数据实体。
  const HomePageData({
    required this.banners,
    required this.coupons,
    required this.categories,
    required this.flashSale,
    required this.goods,
    required this.recommend,
  });

  final List<HomeBanner> banners;
  final List<HomeCoupon> coupons;
  final List<HomeCategory> categories;
  final List<HomeGoods> flashSale;
  final List<HomeGoods> goods;
  final List<HomeGoods> recommend;
}
