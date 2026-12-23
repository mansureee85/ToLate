class AppSettingsModel {
  final bool notificationsEnabled;
  final int reminderDaysBefore;
  final bool loanReminderEnabled;
  final bool cardReminderEnabled;
  final bool mealReminderEnabled;
  final bool reimbursementReminderEnabled;
  final bool schoolFeeAlarmEnabled;
  final String? lastSchoolFeePaidMonth;
  final bool internetBillAlarmEnabled;
  final String? lastInternetBillPaidMonth;
  final List<String> customCategories;
  final List<String> customItems;
  final List<String> customUnits;
  final List<String> customPaymentSources;
  final List<String> customPaymentMethods;
  final List<String> customIncomeSources;
  final String? lastBackupDate;
  final String activeUser;
  final String adminPin;

  AppSettingsModel({
    this.notificationsEnabled = true,
    this.reminderDaysBefore = 3,
    this.loanReminderEnabled = true,
    this.cardReminderEnabled = true,
    this.mealReminderEnabled = true,
    this.reimbursementReminderEnabled = true,
    this.schoolFeeAlarmEnabled = true,
    this.lastSchoolFeePaidMonth,
    this.internetBillAlarmEnabled = true,
    this.lastInternetBillPaidMonth,
    this.customCategories = const [],
    this.customItems = const [],
    this.customUnits = const [],
    this.customPaymentSources = const [],
    this.customPaymentMethods = const [],
    this.customIncomeSources = const [],
    this.lastBackupDate,
    this.activeUser = 'Self (নিজের জন্য)',
    this.adminPin = '1234',
  });

  AppSettingsModel copyWith({
    bool? notificationsEnabled,
    int? reminderDaysBefore,
    bool? loanReminderEnabled,
    bool? cardReminderEnabled,
    bool? mealReminderEnabled,
    bool? reimbursementReminderEnabled,
    bool? schoolFeeAlarmEnabled,
    String? lastSchoolFeePaidMonth,
    bool? internetBillAlarmEnabled,
    String? lastInternetBillPaidMonth,
    List<String>? customCategories,
    List<String>? customItems,
    List<String>? customUnits,
    List<String>? customPaymentSources,
    List<String>? customPaymentMethods,
    List<String>? customIncomeSources,
    String? lastBackupDate,
    String? activeUser,
    String? adminPin,
  }) {
    return AppSettingsModel(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      loanReminderEnabled: loanReminderEnabled ?? this.loanReminderEnabled,
      cardReminderEnabled: cardReminderEnabled ?? this.cardReminderEnabled,
      mealReminderEnabled: mealReminderEnabled ?? this.mealReminderEnabled,
      reimbursementReminderEnabled:
          reimbursementReminderEnabled ?? this.reimbursementReminderEnabled,
      schoolFeeAlarmEnabled: schoolFeeAlarmEnabled ?? this.schoolFeeAlarmEnabled,
      lastSchoolFeePaidMonth:
          lastSchoolFeePaidMonth ?? this.lastSchoolFeePaidMonth,
      internetBillAlarmEnabled:
          internetBillAlarmEnabled ?? this.internetBillAlarmEnabled,
      lastInternetBillPaidMonth:
          lastInternetBillPaidMonth ?? this.lastInternetBillPaidMonth,
      customCategories: customCategories ?? this.customCategories,
      customItems: customItems ?? this.customItems,
      customUnits: customUnits ?? this.customUnits,
      customPaymentSources: customPaymentSources ?? this.customPaymentSources,
      customPaymentMethods: customPaymentMethods ?? this.customPaymentMethods,
      customIncomeSources: customIncomeSources ?? this.customIncomeSources,
      lastBackupDate: lastBackupDate ?? this.lastBackupDate,
      activeUser: activeUser ?? this.activeUser,
      adminPin: adminPin ?? this.adminPin,
    );
  }

  Map<String, dynamic> toMap() => {
    'notificationsEnabled': notificationsEnabled,
    'reminderDaysBefore': reminderDaysBefore,
    'loanReminderEnabled': loanReminderEnabled,
    'cardReminderEnabled': cardReminderEnabled,
    'mealReminderEnabled': mealReminderEnabled,
    'reimbursementReminderEnabled': reimbursementReminderEnabled,
    'schoolFeeAlarmEnabled': schoolFeeAlarmEnabled,
    'lastSchoolFeePaidMonth': lastSchoolFeePaidMonth,
    'internetBillAlarmEnabled': internetBillAlarmEnabled,
    'lastInternetBillPaidMonth': lastInternetBillPaidMonth,
    'customCategories': customCategories,
    'customItems': customItems,
    'customUnits': customUnits,
    'customPaymentSources': customPaymentSources,
    'customPaymentMethods': customPaymentMethods,
    'customIncomeSources': customIncomeSources,
    'lastBackupDate': lastBackupDate,
    'activeUser': activeUser,
    'adminPin': adminPin,
  };

  factory AppSettingsModel.fromMap(Map<String, dynamic> map) {
    return AppSettingsModel(
      notificationsEnabled: map['notificationsEnabled'] ?? true,
      reminderDaysBefore: (map['reminderDaysBefore'] ?? 3).toInt(),
      loanReminderEnabled: map['loanReminderEnabled'] ?? true,
      cardReminderEnabled: map['cardReminderEnabled'] ?? true,
      mealReminderEnabled: map['mealReminderEnabled'] ?? true,
      reimbursementReminderEnabled: map['reimbursementReminderEnabled'] ?? true,
      schoolFeeAlarmEnabled: map['schoolFeeAlarmEnabled'] ?? true,
      lastSchoolFeePaidMonth: map['lastSchoolFeePaidMonth'],
      internetBillAlarmEnabled: map['internetBillAlarmEnabled'] ?? true,
      lastInternetBillPaidMonth: map['lastInternetBillPaidMonth'],
      customCategories: List<String>.from(map['customCategories'] ?? []),
      customItems: List<String>.from(map['customItems'] ?? []),
      customUnits: List<String>.from(map['customUnits'] ?? []),
      customPaymentSources: List<String>.from(map['customPaymentSources'] ?? []),
      customPaymentMethods: List<String>.from(map['customPaymentMethods'] ?? []),
      customIncomeSources: List<String>.from(map['customIncomeSources'] ?? []),
      lastBackupDate: map['lastBackupDate'],
      activeUser: map['activeUser'] ?? 'Self (নিজের জন্য)',
      adminPin: map['adminPin'] ?? '1234',
    );
  }
}

