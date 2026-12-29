import '../../../core/constants/app_config.dart';

class HouseImageModel {
  final int id;
  final int houseId;
  final String imagePath;
  final bool isCover;

  const HouseImageModel({
    required this.id,
    required this.houseId,
    required this.imagePath,
    this.isCover = false,
  });

  String get fullUrl => AppConfig.resolveImageUrl(imagePath);

  factory HouseImageModel.fromJson(Map<String, dynamic> json) {
    final rawPath = json['url']?.toString().isNotEmpty == true
        ? json['url'].toString()
        : (json['image_path']?.toString() ?? '');
    return HouseImageModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      houseId: (json['house_id'] as num?)?.toInt() ?? 0,
      imagePath: rawPath,
      isCover: json['is_cover'] == true || json['is_cover'] == 1,
    );
  }
}

class HouseOwnerModel {
  final int id;
  final String firstName;
  final String lastName;
  final String? phone;

  const HouseOwnerModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.phone,
  });

  String get fullName => '$firstName $lastName'.trim();

  factory HouseOwnerModel.fromJson(Map<String, dynamic> json) {
    return HouseOwnerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      phone: json['phone']?.toString(),
    );
  }
}

class HouseAccessModel {
  final bool isLocked;
  final bool isOwner;
  final bool hasActiveAccess;
  final bool canViewOwnerPhone;

  const HouseAccessModel({
    required this.isLocked,
    required this.isOwner,
    required this.hasActiveAccess,
    required this.canViewOwnerPhone,
  });

  factory HouseAccessModel.fromJson(Map<String, dynamic> json) {
    return HouseAccessModel(
      isLocked: json['is_locked'] == true,
      isOwner: json['is_owner'] == true,
      hasActiveAccess: json['has_active_access'] == true,
      canViewOwnerPhone: json['can_view_owner_phone'] == true,
    );
  }
}

class HouseModel {
  final int id;
  final int ownerId;
  final String title;
  final String description;
  final double price;
  final String? province;
  final String city;
  final String district;
  final int bedrooms;
  final int? bathrooms;
  final String? area;
  final String type; // rent | sale
  final String? propertyKind;
  final String? paymentMode;
  final String? paymentCondition;
  final bool isFurnished;
  final String status; // active | rented | sold | inactive
  final bool isFavorite;
  final bool isUnlocked;
  final List<HouseImageModel> images;
  final HouseOwnerModel? owner;
  final HouseAccessModel? access;
  final DateTime? createdAt;

  const HouseModel({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.description,
    required this.price,
    this.province,
    required this.city,
    required this.district,
    required this.bedrooms,
    this.bathrooms,
    this.area,
    required this.type,
    this.propertyKind,
    this.paymentMode,
    this.paymentCondition,
    this.isFurnished = false,
    this.status = 'active',
    this.isFavorite = false,
    this.isUnlocked = false,
    this.images = const [],
    this.owner,
    this.access,
    this.createdAt,
  });

  String? get coverUrl {
    if (images.isEmpty) return null;
    final cover = images.where((e) => e.isCover).firstOrNull ?? images.first;
    final url = cover.fullUrl;
    return url.isEmpty ? null : url;
  }

  factory HouseModel.fromJson(Map<String, dynamic> json) {
    final imgsRaw = json['images'];
    final imgs = imgsRaw is List
        ? imgsRaw
            .whereType<Map>()
            .map((e) => HouseImageModel.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <HouseImageModel>[];

    return HouseModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      ownerId: (json['owner_id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      province: json['province']?.toString(),
      city: json['city']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      bedrooms: (json['bedrooms'] as num?)?.toInt() ?? 1,
      bathrooms: (json['bathrooms'] as num?)?.toInt(),
      area: json['area']?.toString(),
      type: json['type']?.toString() ?? 'rent',
      propertyKind: json['property_kind']?.toString(),
      paymentMode: json['payment_mode']?.toString(),
      paymentCondition: json['payment_condition']?.toString(),
      isFurnished: json['is_furnished'] == true || json['is_furnished'] == 1,
      status: json['status']?.toString() ?? 'active',
      isFavorite: json['is_favorite'] == true,
      isUnlocked: json['is_unlocked'] == true,
      images: imgs,
      owner: json['owner'] is Map
          ? HouseOwnerModel.fromJson(
              Map<String, dynamic>.from(json['owner'] as Map),
            )
          : null,
      access: json['access'] is Map
          ? HouseAccessModel.fromJson(
              Map<String, dynamic>.from(json['access'] as Map),
            )
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

class SeekerAlertModel {
  final int id;
  final String? keywords;
  final String city;
  final String? district;
  final double? minPrice;
  final double? maxPrice;
  final int? bedrooms;
  final bool isFurnished;
  final int matchesCount;

  const SeekerAlertModel({
    required this.id,
    this.keywords,
    required this.city,
    this.district,
    this.minPrice,
    this.maxPrice,
    this.bedrooms,
    this.isFurnished = false,
    this.matchesCount = 0,
  });

  factory SeekerAlertModel.fromJson(Map<String, dynamic> json) {
    return SeekerAlertModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      keywords: json['keywords']?.toString(),
      city: json['city']?.toString() ?? '',
      district: json['district']?.toString(),
      minPrice: double.tryParse(json['min_price']?.toString() ?? ''),
      maxPrice: double.tryParse(json['max_price']?.toString() ?? ''),
      bedrooms: (json['bedrooms'] as num?)?.toInt(),
      isFurnished: json['is_furnished'] == true || json['is_furnished'] == 1,
      matchesCount: (json['matches_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class AlertNotificationModel {
  final int id;
  final int houseId;
  final bool isRead;
  final HouseModel? house;
  final DateTime? createdAt;

  const AlertNotificationModel({
    required this.id,
    required this.houseId,
    required this.isRead,
    this.house,
    this.createdAt,
  });

  factory AlertNotificationModel.fromJson(Map<String, dynamic> json) {
    return AlertNotificationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      houseId: (json['house_id'] as num?)?.toInt() ?? 0,
      isRead: json['is_read'] == true || json['is_read'] == 1,
      house: json['house'] is Map
          ? HouseModel.fromJson(Map<String, dynamic>.from(json['house'] as Map))
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
