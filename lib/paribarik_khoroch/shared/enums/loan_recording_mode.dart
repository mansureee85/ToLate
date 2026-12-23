enum LoanRecordingMode {
  autoPost,
  confirmBeforePost;

  String get displayName {
    switch (this) {
      case LoanRecordingMode.autoPost:
        return 'Auto Post';
      case LoanRecordingMode.confirmBeforePost:
        return 'Confirm Before Post (Recommended)';
    }
  }
}

