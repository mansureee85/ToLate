class BrandingValidator {
  static String? validateAppName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'App name cannot be empty';
    }
    if (value.trim().length < 2) {
      return 'App name must be at least 2 characters';
    }
    return null;
  }

  static String? validateAppNameBangla(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bangla name cannot be empty';
    }
    return null;
  }

  static String? validateTagline(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Tagline cannot be empty';
    }
    return null;
  }

  static String? validateDuration(int? duration) {
    if (duration == null || duration < 1 || duration > 10) {
      return 'Duration must be between 1 and 10 seconds';
    }
    return null;
  }
}

