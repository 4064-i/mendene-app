import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_providers.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/house_model.dart';

class HouseFilter {
  final String query;
  final String? province;
  final String? city;
  final String? type; // rent | sale
  final String? propertyKind;
  final bool? isFurnished;
  final double? priceMin;
  final double? priceMax;
  final int? bedrooms;

  const HouseFilter({
    this.query = '',
    this.province,
    this.city,
    this.type,
    this.propertyKind,
    this.isFurnished,
    this.priceMin,
    this.priceMax,
    this.bedrooms,
  });

  HouseFilter copyWith({
    String? query,
    String? province,
    bool clearProvince = false,
    String? city,
    bool clearCity = false,
    String? type,
    bool clearType = false,
    String? propertyKind,
    bool clearKind = false,
    bool? isFurnished,
    bool clearFurnished = false,
    double? priceMin,
    bool clearPriceMin = false,
    double? priceMax,
    bool clearPriceMax = false,
    int? bedrooms,
    bool clearBedrooms = false,
  }) {
    return HouseFilter(
      query: query ?? this.query,
      province: clearProvince ? null : (province ?? this.province),
      city: clearCity ? null : (city ?? this.city),
      type: clearType ? null : (type ?? this.type),
      propertyKind: clearKind ? null : (propertyKind ?? this.propertyKind),
      isFurnished: clearFurnished ? null : (isFurnished ?? this.isFurnished),
      priceMin: clearPriceMin ? null : (priceMin ?? this.priceMin),
      priceMax: clearPriceMax ? null : (priceMax ?? this.priceMax),
      bedrooms: clearBedrooms ? null : (bedrooms ?? this.bedrooms),
    );
  }
}

final houseFilterProvider = NotifierProvider<HouseFilterNotifier, HouseFilter>(
  HouseFilterNotifier.new,
);

class HouseFilterNotifier extends Notifier<HouseFilter> {
  @override
  HouseFilter build() => const HouseFilter();

  void update(HouseFilter next) => state = next;
  void reset() => state = const HouseFilter();
}

final housesProvider = FutureProvider<List<HouseModel>>((ref) async {
  ref.watch(authProvider.select((s) => s.value?.id));
  ref.watch(authProvider.select((s) => s.value?.passExpiresAt));
  final filter = ref.watch(houseFilterProvider);
  final dio = ref.read(apiClientProvider).dio;

  final params = <String, dynamic>{};
  if (filter.query.trim().isNotEmpty) params['q'] = filter.query.trim();
  if (filter.province != null && filter.province!.isNotEmpty) {
    params['province'] = filter.province;
  }
  if (filter.city != null && filter.city!.isNotEmpty) {
    params['city'] = filter.city;
  }
  if (filter.type != null && filter.type!.isNotEmpty) {
    params['type'] = filter.type;
  }
  if (filter.propertyKind != null && filter.propertyKind!.isNotEmpty) {
    params['property_kind'] = filter.propertyKind;
  }
  if (filter.isFurnished != null) {
    params['is_furnished'] = filter.isFurnished! ? 1 : 0;
  }
  if (filter.priceMin != null) {
    params['price_min'] = filter.priceMin;
  }
  if (filter.priceMax != null) {
    params['price_max'] = filter.priceMax;
  }
  if (filter.bedrooms != null) {
    params['bedrooms'] = filter.bedrooms;
  }

  final res = await dio.get('/houses', queryParameters: params);
  final raw = res.data;
  final List list = raw is Map && raw['data'] is List
      ? raw['data'] as List
      : (raw is List ? raw : const []);

  return list
      .whereType<Map>()
      .map((e) => HouseModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});

final houseDetailProvider =
    FutureProvider.family<HouseModel, int>((ref, id) async {
  ref.watch(authProvider.select((s) => s.value?.id));
  ref.watch(authProvider.select((s) => s.value?.passExpiresAt));
  final dio = ref.read(apiClientProvider).dio;
  final res = await dio.get('/houses/$id');
  return HouseModel.fromJson(Map<String, dynamic>.from(res.data as Map));
});

final myHousesProvider = FutureProvider<List<HouseModel>>((ref) async {
  final dio = ref.read(apiClientProvider).dio;
  final res = await dio.get('/my-houses');
  final list = res.data is List ? res.data as List : const [];
  return list
      .whereType<Map>()
      .map((e) => HouseModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});

final favoritesProvider = FutureProvider<List<HouseModel>>((ref) async {
  final dio = ref.read(apiClientProvider).dio;
  final res = await dio.get('/favorites');
  final list = res.data is List ? res.data as List : const [];
  return list
      .whereType<Map>()
      .map((e) => HouseModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});

final alertsProvider = FutureProvider<List<SeekerAlertModel>>((ref) async {
  final dio = ref.read(apiClientProvider).dio;
  final res = await dio.get('/alerts');
  final list = res.data is List ? res.data as List : const [];
  return list
      .whereType<Map>()
      .map((e) => SeekerAlertModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});

final alertNotificationsProvider =
    FutureProvider<List<AlertNotificationModel>>((ref) async {
  final dio = ref.read(apiClientProvider).dio;
  final res = await dio.get('/alerts/notifications');
  final list = res.data is List ? res.data as List : const [];
  return list
      .whereType<Map>()
      .map((e) => AlertNotificationModel.fromJson(Map<String, dynamic>.from(e)))
      .toList();
});
