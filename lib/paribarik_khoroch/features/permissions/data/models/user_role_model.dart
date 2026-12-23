class UserRoleModel {
  final String userId;
  final String role; // 'superAdmin', 'admin', 'user'
  final bool officeAccess;
  final String displayName;
  final String? email;

  const UserRoleModel({
    required this.userId,
    required this.role,
    this.officeAccess = false,
    required this.displayName,
    this.email,
  });

  bool get isSuperAdmin => role == 'superAdmin';
  bool get isAdmin => role == 'admin' || role == 'superAdmin';
  bool get canAccessOffice => isSuperAdmin || officeAccess;
  bool get isSarmin => displayName.toLowerCase().contains('sarmin') || displayName.toLowerCase().contains('sharmin');

  factory UserRoleModel.forUser(String userName) {
    final lower = userName.toLowerCase();
    if (lower.contains('mansur')) {
      return UserRoleModel(
        userId: 'mansur_admin',
        role: 'superAdmin',
        officeAccess: true,
        displayName: 'Mansur Rahman',
      );
    }
    if (lower.contains('sarmin') || lower.contains('sharmin')) {
      return const UserRoleModel(
        userId: 'sarmin_user',
        role: 'user',
        officeAccess: false,
        displayName: 'Sarmin Khatun',
      );
    }
    return UserRoleModel(
      userId: 'default_user',
      role: 'user',
      officeAccess: false,
      displayName: userName,
    );
  }

  Map<String, dynamic> toMap() => {
    'userId': userId,
    'role': role,
    'officeAccess': officeAccess,
    'displayName': displayName,
    'email': email,
  };

  factory UserRoleModel.fromMap(Map<String, dynamic> map) {
    return UserRoleModel(
      userId: map['userId'] ?? '',
      role: map['role'] ?? 'user',
      officeAccess: map['officeAccess'] ?? false,
      displayName: map['displayName'] ?? '',
      email: map['email'],
    );
  }
}

