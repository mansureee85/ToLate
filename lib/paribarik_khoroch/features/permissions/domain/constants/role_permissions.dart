class RolePermissions {
  static const String featureOfficeExpense = 'office_expense';
  static const String featureOfficeMeal = 'office_meal';
  static const String featureOfficePersonal = 'office_personal';
  static const String featureOfficeReimbursement = 'office_reimbursement';
  static const String featureAdminPanel = 'admin_panel';

  static bool canAccessFeature({
    required String feature,
    required String role,
    required bool officeAccess,
  }) {
    if (role == 'superAdmin') return true;

    if (feature.startsWith('office_')) {
      return officeAccess;
    }

    if (feature == featureAdminPanel) {
      return role == 'admin' || role == 'superAdmin';
    }

    return true;
  }
}

