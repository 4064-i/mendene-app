class UserModel {
  final int id;
  final String firstName;
  final String lastName;
  final String phone;
  final String role;
  final bool isBanned;
  final DateTime? passExpiresAt;
  final DateTime? createdAt;

  const UserModel({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.role,
    this.isBanned = false,
    this.passExpiresAt,
    this.createdAt,
  });

  String get fullName => '$firstName $lastName'.trim();

  bool get isAdmin => role == 'admin';
  bool get isSubAdmin => role == 'sub_admin';
  bool get isAssociate => role == 'associer';
  bool get isOwner => role == 'owner';
  bool get isPrivileged => isAdmin || isSubAdmin || isAssociate;

  /// Aligné avec gEW() de la version en ligne : vérifie uniquement pass_expires_at > now.
  bool get hasActivePass {
    if (passExpiresAt == null) return false;
    return passExpiresAt!.isAfter(DateTime.now());
  }

  /// Peut accéder au catalogue / explorer sans passer par le paywall.
  bool get canExplore => isPrivileged || hasActivePass;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      role: json['role']?.toString() ?? 'seeker',
      isBanned: json['is_banned'] == true || json['is_banned'] == 1,
      passExpiresAt: json['pass_expires_at'] != null
          ? DateTime.tryParse(json['pass_expires_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
