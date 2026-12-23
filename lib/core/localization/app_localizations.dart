import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/property_enums.dart';
import '../services/settings_preferences_service.dart';

/// Reactive Bangla / English localization helper powered by [SettingsPreferencesService].
extension AppLocalizationX on BuildContext {
  /// Watches the active language so widgets rebuild instantly on language switch.
  /// Safely defaults to Bangla (`false`) if [SettingsPreferencesService] is not
  /// present in an isolated widget test tree.
  bool get isEnglish {
    try {
      return watch<SettingsPreferencesService>().languageCode == 'en';
    } on ProviderNotFoundException {
      return false;
    }
  }

  /// Reads the active language without subscribing (safe inside callbacks/SnackBars).
  bool get isEnglishRead {
    try {
      return read<SettingsPreferencesService>().languageCode == 'en';
    } on ProviderNotFoundException {
      return false;
    }
  }

  /// Returns [en] when English is selected, otherwise [bn].
  String tr(String bn, String en) => isEnglish ? en : bn;

  /// Callback-safe version of [tr].
  String trRead(String bn, String en) => isEnglishRead ? en : bn;
}

/// Bilingual helpers for [PropertyIntent].
extension PropertyIntentL10n on PropertyIntent {
  String displayName(bool isEn) => isEn ? displayNameEn : displayNameBn;

  String shortDefinition(bool isEn) {
    if (!isEn) return shortDefinitionBn;
    switch (this) {
      case PropertyIntent.flatRent:
        return 'Modern apartment unit in a multi-story building (typically with lift, security & parking)';
      case PropertyIntent.houseRent:
        return 'Independent single/duplex house or full residential home';
      case PropertyIntent.messSeat:
        return 'Dedicated student or working bachelor mess / hostel seat or room';
      case PropertyIntent.sublet:
        return 'A separate room or roommate rented inside an existing family or tenant flat';
      case PropertyIntent.houseWanted:
        return 'Post your preferred area & budget as a tenant looking for a home or seat';
      case PropertyIntent.roomRent:
        return 'Independent single room suitable for one person or bachelor';
      case PropertyIntent.flatSale:
        return 'Ready or under-construction apartment flat buy/sell';
      case PropertyIntent.houseSale:
        return 'Complete house with land buy/sell';
      case PropertyIntent.landSale:
        return 'Residential plot or land suitable for building a home';
      case PropertyIntent.commercialLandSale:
        return 'Commercial or business-use land';
      case PropertyIntent.agriculturalLandSale:
        return 'Agricultural or farming land';
      case PropertyIntent.officeRent:
        return 'Corporate, IT, or commercial office space for rent';
      case PropertyIntent.officeSale:
        return 'Commercial office space buy/sell';
      case PropertyIntent.shopRent:
        return 'Market or roadside shop / showroom for rent';
      case PropertyIntent.shopSale:
        return 'Shop or commercial showroom buy/sell';
      case PropertyIntent.other:
        return 'Other property, warehouse, or garage';
    }
  }
}
