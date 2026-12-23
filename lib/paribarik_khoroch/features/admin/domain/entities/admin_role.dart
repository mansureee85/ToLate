enum AdminRoleType {
  superAdmin,
  admin,
  user,
}

class AdminUser {
  final String userId;
  final String email;
  final String displayName;
  final AdminRoleType role;
  final DateTime addedAt;
  final String addedBy;
  final bool isActive;

  const AdminUser({
    required this.userId,
    required this.email,
    required this.displayName,
    required this.role,
    required this.addedAt,
    required this.addedBy,
    this.isActive = true,
  });

  bool get isSuperAdmin => role == AdminRoleType.superAdmin;
  bool get isAdminOrSuper => role == AdminRoleType.superAdmin || role == AdminRoleType.admin;

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'email': email,
      'displayName': displayName,
      'role': role == AdminRoleType.superAdmin ? 'superAdmin' : 'admin',
      'addedAt': addedAt.toIso8601String(),
      'addedBy': addedBy,
      'isActive': isActive,
    };
  }

  factory AdminUser.fromMap(Map<String, dynamic> map, String id) {
    return AdminUser(
      userId: id,
      email: map['email'] as String? ?? '',
      displayName: map['displayName'] as String? ?? '',
      role: map['role'] == 'superAdmin' ? AdminRoleType.superAdmin : AdminRoleType.admin,
      addedAt: map['addedAt'] != null
          ? DateTime.tryParse(map['addedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      addedBy: map['addedBy'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
    );
  }
}

