import 'dart:convert';

class BrandingConfig {
  final String appName;
  final String appNameBangla;
  final String tagline;
  final String logoUrl;
  final String logoStoragePath;
  final String? logoThumbnailUrl;
  final String splashBackgroundColor; // hex e.g. #3F51B5
  final int splashDurationSeconds;
  final bool showTaglineOnSplash;
  final int version;

  const BrandingConfig({
    required this.appName,
    required this.appNameBangla,
    required this.tagline,
    required this.logoUrl,
    required this.logoStoragePath,
    this.logoThumbnailUrl,
    required this.splashBackgroundColor,
    required this.splashDurationSeconds,
    required this.showTaglineOnSplash,
    required this.version,
  });

  factory BrandingConfig.defaults() => const BrandingConfig(
        appName: 'Paribarik Khoroch',
        appNameBangla: 'পারিবারিক খরচ',
        tagline: 'পরিবার, অফিস, ঋণ — সব হিসাব এক অ্যাপে।',
        logoUrl: '',
        logoStoragePath: '',
        splashBackgroundColor: '#3F51B5',
        splashDurationSeconds: 2,
        showTaglineOnSplash: true,
        version: 1,
      );

  BrandingConfig copyWith({
    String? appName,
    String? appNameBangla,
    String? tagline,
    String? logoUrl,
    String? logoStoragePath,
    String? logoThumbnailUrl,
    String? splashBackgroundColor,
    int? splashDurationSeconds,
    bool? showTaglineOnSplash,
    int? version,
  }) {
    return BrandingConfig(
      appName: appName ?? this.appName,
      appNameBangla: appNameBangla ?? this.appNameBangla,
      tagline: tagline ?? this.tagline,
      logoUrl: logoUrl ?? this.logoUrl,
      logoStoragePath: logoStoragePath ?? this.logoStoragePath,
      logoThumbnailUrl: logoThumbnailUrl ?? this.logoThumbnailUrl,
      splashBackgroundColor: splashBackgroundColor ?? this.splashBackgroundColor,
      splashDurationSeconds: splashDurationSeconds ?? this.splashDurationSeconds,
      showTaglineOnSplash: showTaglineOnSplash ?? this.showTaglineOnSplash,
      version: version ?? this.version,
    );
  }

  Map<String, dynamic> toMap() => {
        'appName': appName,
        'appNameBangla': appNameBangla,
        'tagline': tagline,
        'logoUrl': logoUrl,
        'logoStoragePath': logoStoragePath,
        'logoThumbnailUrl': logoThumbnailUrl,
        'splashBackgroundColor': splashBackgroundColor,
        'splashDurationSeconds': splashDurationSeconds,
        'showTaglineOnSplash': showTaglineOnSplash,
        'version': version,
      };

  factory BrandingConfig.fromMap(Map<String, dynamic> map) {
    return BrandingConfig(
      appName: map['appName'] as String? ?? 'Paribarik Khoroch',
      appNameBangla: map['appNameBangla'] as String? ?? 'পারিবারিক খরচ',
      tagline: map['tagline'] as String? ?? 'পরিবার, অফিস, ঋণ — সব হিসাব এক অ্যাপে।',
      logoUrl: map['logoUrl'] as String? ?? '',
      logoStoragePath: map['logoStoragePath'] as String? ?? '',
      logoThumbnailUrl: map['logoThumbnailUrl'] as String?,
      splashBackgroundColor: map['splashBackgroundColor'] as String? ?? '#3F51B5',
      splashDurationSeconds: (map['splashDurationSeconds'] as num?)?.toInt() ?? 2,
      showTaglineOnSplash: map['showTaglineOnSplash'] as bool? ?? true,
      version: (map['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class ThemeConfig {
  final String primaryColor; // hex e.g. #3F51B5
  final String accentColor; // hex e.g. #FFB300
  final String successColor; // #16A34A
  final String dangerColor; // #DC2626
  final String warningColor; // #F59E0B
  final String infoColor; // #0284C7
  final bool enableDarkMode;
  final String defaultThemeMode; // "system", "light", "dark"
  final int version;

  const ThemeConfig({
    required this.primaryColor,
    required this.accentColor,
    required this.successColor,
    required this.dangerColor,
    required this.warningColor,
    required this.infoColor,
    required this.enableDarkMode,
    required this.defaultThemeMode,
    required this.version,
  });

  factory ThemeConfig.defaults() => const ThemeConfig(
        primaryColor: '#3F51B5',
        accentColor: '#FFB300',
        successColor: '#16A34A',
        dangerColor: '#DC2626',
        warningColor: '#F59E0B',
        infoColor: '#0284C7',
        enableDarkMode: false,
        defaultThemeMode: 'light',
        version: 1,
      );

  ThemeConfig copyWith({
    String? primaryColor,
    String? accentColor,
    String? successColor,
    String? dangerColor,
    String? warningColor,
    String? infoColor,
    bool? enableDarkMode,
    String? defaultThemeMode,
    int? version,
  }) {
    return ThemeConfig(
      primaryColor: primaryColor ?? this.primaryColor,
      accentColor: accentColor ?? this.accentColor,
      successColor: successColor ?? this.successColor,
      dangerColor: dangerColor ?? this.dangerColor,
      warningColor: warningColor ?? this.warningColor,
      infoColor: infoColor ?? this.infoColor,
      enableDarkMode: enableDarkMode ?? this.enableDarkMode,
      defaultThemeMode: defaultThemeMode ?? this.defaultThemeMode,
      version: version ?? this.version,
    );
  }

  Map<String, dynamic> toMap() => {
        'primaryColor': primaryColor,
        'accentColor': accentColor,
        'successColor': successColor,
        'dangerColor': dangerColor,
        'warningColor': warningColor,
        'infoColor': infoColor,
        'enableDarkMode': enableDarkMode,
        'defaultThemeMode': defaultThemeMode,
        'version': version,
      };

  factory ThemeConfig.fromMap(Map<String, dynamic> map) {
    return ThemeConfig(
      primaryColor: map['primaryColor'] as String? ?? '#3F51B5',
      accentColor: map['accentColor'] as String? ?? '#FFB300',
      successColor: map['successColor'] as String? ?? '#16A34A',
      dangerColor: map['dangerColor'] as String? ?? '#DC2626',
      warningColor: map['warningColor'] as String? ?? '#F59E0B',
      infoColor: map['infoColor'] as String? ?? '#0284C7',
      enableDarkMode: map['enableDarkMode'] as bool? ?? false,
      defaultThemeMode: map['defaultThemeMode'] as String? ?? 'light',
      version: (map['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class ContentConfig {
  final String aboutDescription;
  final String developerName;
  final String contactEmail;
  final String emptyStateExpenses;
  final String emptyStateIncome;
  final String emptyStateReports;
  final String errorNetwork;
  final String errorGeneric;
  final int version;

  const ContentConfig({
    required this.aboutDescription,
    required this.developerName,
    required this.contactEmail,
    required this.emptyStateExpenses,
    required this.emptyStateIncome,
    required this.emptyStateReports,
    required this.errorNetwork,
    required this.errorGeneric,
    required this.version,
  });

  factory ContentConfig.defaults() => const ContentConfig(
        aboutDescription: 'পরিবারের আয়, ব্যয়, ঋণ, এবং সঞ্চয় — সব হিসাব এক জায়গায়।',
        developerName: 'Mansur Rahman',
        contactEmail: 'mansur.rahman.dev@gmail.com',
        emptyStateExpenses: 'এই মাসে কোনো খরচ যোগ করা হয়নি',
        emptyStateIncome: 'এই মাসে কোনো আয় যোগ করা হয়নি',
        emptyStateReports: 'কোনো রিপোর্ট ডেটা পাওয়া যায়নি',
        errorNetwork: 'অনুগ্রহ করে আপনার ইন্টারনেট সংযোগ চেক করুন।',
        errorGeneric: 'Paribarik Khoroch একটি সমস্যায় পড়েছে। আবার চেষ্টা করুন।',
        version: 1,
      );

  ContentConfig copyWith({
    String? aboutDescription,
    String? developerName,
    String? contactEmail,
    String? emptyStateExpenses,
    String? emptyStateIncome,
    String? emptyStateReports,
    String? errorNetwork,
    String? errorGeneric,
    int? version,
  }) {
    return ContentConfig(
      aboutDescription: aboutDescription ?? this.aboutDescription,
      developerName: developerName ?? this.developerName,
      contactEmail: contactEmail ?? this.contactEmail,
      emptyStateExpenses: emptyStateExpenses ?? this.emptyStateExpenses,
      emptyStateIncome: emptyStateIncome ?? this.emptyStateIncome,
      emptyStateReports: emptyStateReports ?? this.emptyStateReports,
      errorNetwork: errorNetwork ?? this.errorNetwork,
      errorGeneric: errorGeneric ?? this.errorGeneric,
      version: version ?? this.version,
    );
  }

  Map<String, dynamic> toMap() => {
        'aboutDescription': aboutDescription,
        'developerName': developerName,
        'contactEmail': contactEmail,
        'emptyStateExpenses': emptyStateExpenses,
        'emptyStateIncome': emptyStateIncome,
        'emptyStateReports': emptyStateReports,
        'errorNetwork': errorNetwork,
        'errorGeneric': errorGeneric,
        'version': version,
      };

  factory ContentConfig.fromMap(Map<String, dynamic> map) {
    return ContentConfig(
      aboutDescription: map['aboutDescription'] as String? ?? 'পরিবারের আয়, ব্যয়, ঋণ, এবং সঞ্চয় — সব হিসাব এক জায়গায়।',
      developerName: map['developerName'] as String? ?? 'Mansur Rahman',
      contactEmail: map['contactEmail'] as String? ?? 'mansur.rahman.dev@gmail.com',
      emptyStateExpenses: map['emptyStateExpenses'] as String? ?? 'এই মাসে কোনো খরচ যোগ করা হয়নি',
      emptyStateIncome: map['emptyStateIncome'] as String? ?? 'এই মাসে কোনো আয় যোগ করা হয়নি',
      emptyStateReports: map['emptyStateReports'] as String? ?? 'কোনো রিপোর্ট ডেটা পাওয়া যায়নি',
      errorNetwork: map['errorNetwork'] as String? ?? 'অনুগ্রহ করে আপনার ইন্টারনেট সংযোগ চেক করুন।',
      errorGeneric: map['errorGeneric'] as String? ?? 'Paribarik Khoroch একটি সমস্যায় পড়েছে। আবার চেষ্টা করুন।',
      version: (map['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class FeatureFlags {
  final bool aiReceiptReading;
  final bool voiceEntry;
  final bool charts;
  final bool pdfExport;
  final bool excelExport;
  final bool notifications;
  final bool officeModule;
  final bool creditCardModule;
  final bool loanModule;
  final bool mealModule;
  final bool transportModule;
  final bool backupRestore;
  final int version;

  const FeatureFlags({
    required this.aiReceiptReading,
    required this.voiceEntry,
    required this.charts,
    required this.pdfExport,
    required this.excelExport,
    required this.notifications,
    required this.officeModule,
    required this.creditCardModule,
    required this.loanModule,
    required this.mealModule,
    required this.transportModule,
    required this.backupRestore,
    required this.version,
  });

  factory FeatureFlags.defaults() => const FeatureFlags(
        aiReceiptReading: true,
        voiceEntry: true,
        charts: true,
        pdfExport: true,
        excelExport: true,
        notifications: true,
        officeModule: true,
        creditCardModule: true,
        loanModule: true,
        mealModule: true,
        transportModule: true,
        backupRestore: true,
        version: 1,
      );

  FeatureFlags copyWith({
    bool? aiReceiptReading,
    bool? voiceEntry,
    bool? charts,
    bool? pdfExport,
    bool? excelExport,
    bool? notifications,
    bool? officeModule,
    bool? creditCardModule,
    bool? loanModule,
    bool? mealModule,
    bool? transportModule,
    bool? backupRestore,
    int? version,
  }) {
    return FeatureFlags(
      aiReceiptReading: aiReceiptReading ?? this.aiReceiptReading,
      voiceEntry: voiceEntry ?? this.voiceEntry,
      charts: charts ?? this.charts,
      pdfExport: pdfExport ?? this.pdfExport,
      excelExport: excelExport ?? this.excelExport,
      notifications: notifications ?? this.notifications,
      officeModule: officeModule ?? this.officeModule,
      creditCardModule: creditCardModule ?? this.creditCardModule,
      loanModule: loanModule ?? this.loanModule,
      mealModule: mealModule ?? this.mealModule,
      transportModule: transportModule ?? this.transportModule,
      backupRestore: backupRestore ?? this.backupRestore,
      version: version ?? this.version,
    );
  }

  Map<String, dynamic> toMap() => {
        'aiReceiptReading': aiReceiptReading,
        'voiceEntry': voiceEntry,
        'charts': charts,
        'pdfExport': pdfExport,
        'excelExport': excelExport,
        'notifications': notifications,
        'officeModule': officeModule,
        'creditCardModule': creditCardModule,
        'loanModule': loanModule,
        'mealModule': mealModule,
        'transportModule': transportModule,
        'backupRestore': backupRestore,
        'version': version,
      };

  factory FeatureFlags.fromMap(Map<String, dynamic> map) {
    return FeatureFlags(
      aiReceiptReading: map['aiReceiptReading'] as bool? ?? true,
      voiceEntry: map['voiceEntry'] as bool? ?? true,
      charts: map['charts'] as bool? ?? true,
      pdfExport: map['pdfExport'] as bool? ?? true,
      excelExport: map['excelExport'] as bool? ?? true,
      notifications: map['notifications'] as bool? ?? true,
      officeModule: map['officeModule'] as bool? ?? true,
      creditCardModule: map['creditCardModule'] as bool? ?? true,
      loanModule: map['loanModule'] as bool? ?? true,
      mealModule: map['mealModule'] as bool? ?? true,
      transportModule: map['transportModule'] as bool? ?? true,
      backupRestore: map['backupRestore'] as bool? ?? true,
      version: (map['version'] as num?)?.toInt() ?? 1,
    );
  }
}

class AppConfig {
  final BrandingConfig branding;
  final ThemeConfig theme;
  final ContentConfig content;
  final FeatureFlags featureFlags;

  const AppConfig({
    required this.branding,
    required this.theme,
    required this.content,
    required this.featureFlags,
  });

  factory AppConfig.defaults() {
    return AppConfig(
      branding: BrandingConfig.defaults(),
      theme: ThemeConfig.defaults(),
      content: ContentConfig.defaults(),
      featureFlags: FeatureFlags.defaults(),
    );
  }

  AppConfig copyWith({
    BrandingConfig? branding,
    ThemeConfig? theme,
    ContentConfig? content,
    FeatureFlags? featureFlags,
  }) {
    return AppConfig(
      branding: branding ?? this.branding,
      theme: theme ?? this.theme,
      content: content ?? this.content,
      featureFlags: featureFlags ?? this.featureFlags,
    );
  }

  Map<String, dynamic> toMap() => {
        'branding': branding.toMap(),
        'theme': theme.toMap(),
        'content': content.toMap(),
        'featureFlags': featureFlags.toMap(),
      };

  factory AppConfig.fromMap(Map<String, dynamic> map) {
    return AppConfig(
      branding: map['branding'] != null
          ? BrandingConfig.fromMap(Map<String, dynamic>.from(map['branding'] as Map))
          : BrandingConfig.defaults(),
      theme: map['theme'] != null
          ? ThemeConfig.fromMap(Map<String, dynamic>.from(map['theme'] as Map))
          : ThemeConfig.defaults(),
      content: map['content'] != null
          ? ContentConfig.fromMap(Map<String, dynamic>.from(map['content'] as Map))
          : ContentConfig.defaults(),
      featureFlags: map['featureFlags'] != null
          ? FeatureFlags.fromMap(Map<String, dynamic>.from(map['featureFlags'] as Map))
          : FeatureFlags.defaults(),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory AppConfig.fromJson(String json) {
    return AppConfig.fromMap(jsonDecode(json) as Map<String, dynamic>);
  }
}

