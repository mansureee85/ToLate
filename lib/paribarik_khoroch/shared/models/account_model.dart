import '../../app/constants/app_constants.dart';

class AccountModel {
  final String id;
  final String name;
  final double openingBalance;
  final double currentBalance;
  final bool isDefault;
  final String? customName;

  AccountModel({
    required this.id,
    required this.name,
    this.openingBalance = 0.0,
    this.currentBalance = 0.0,
    this.isDefault = false,
    this.customName,
  });

  String get displayName => customName ?? name;

  AccountModel copyWith({
    String? id,
    String? name,
    double? openingBalance,
    double? currentBalance,
    bool? isDefault,
    String? customName,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      openingBalance: openingBalance ?? this.openingBalance,
      currentBalance: currentBalance ?? this.currentBalance,
      isDefault: isDefault ?? this.isDefault,
      customName: customName ?? this.customName,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'openingBalance': openingBalance,
    'currentBalance': currentBalance,
    'isDefault': isDefault,
    'customName': customName,
  };

  factory AccountModel.fromMap(Map<String, dynamic> map) {
    return AccountModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      openingBalance: (map['openingBalance'] ?? 0.0).toDouble(),
      currentBalance: (map['currentBalance'] ?? 0.0).toDouble(),
      isDefault: map['isDefault'] ?? false,
      customName: map['customName'],
    );
  }

  static List<AccountModel> get defaultAccounts => [
    AccountModel(id: 'pubali_bank', name: AppConstants.accountPubaliBank, isDefault: true),
    AccountModel(id: 'mansur_pocket', name: AppConstants.accountMansurPocket, isDefault: true),
    AccountModel(id: 'sarmin_money', name: AppConstants.accountSarminMoney, isDefault: true),
    AccountModel(id: 'bkash', name: AppConstants.accountBkash, isDefault: true),
    AccountModel(id: 'nagad', name: AppConstants.accountNagad, isDefault: true),
    AccountModel(id: 'rocket', name: AppConstants.accountRocket, isDefault: true),
  ];
}

