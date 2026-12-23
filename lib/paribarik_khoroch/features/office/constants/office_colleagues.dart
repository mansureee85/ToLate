class OfficeColleagues {
  static const List<String> all = [
    'পরাগ',
    'তারেক',
    'আব্দুর রহিম',
    'সাদিম ইসলাম সিজার',
    'শাহ আলমগীর রনি',
    'মাহমুদুল হাসান (অফিস ইনচার্জ)',
    'তৌহিদ',
    'রাসেল',
    'সোহরাব',
    'আলমগীর',
    'সবাই মিলে',
  ];

  static const List<String> voiceCategories = [
    'Grocery',
    'Food',
    'Office Personal',
    'Office Meal',
    'Office',
    'Transport',
    'Bike Fuel',
    'Education',
    'Medical',
    'Bills',
    'Shopping',
    'Electronics',
    'Home Rent',
    'Charity / Donation',
    'Salary',
    'Income',
    'Other',
  ];

  static List<String> detectFromVoice(String rawText) {
    final l = rawText.toLowerCase();
    final found = <String>[];
    if (l.contains('পরাগ') || l.contains('porag') || l.contains('parag')) found.add('পরাগ');
    if (l.contains('তারেক') || l.contains('tarek') || l.contains('tareq')) found.add('তারেক');
    if (l.contains('আব্দুর রহিম') || l.contains('রহিম') || l.contains('rahim')) found.add('আব্দুর রহিম');
    if (l.contains('সাদিম') || l.contains('সিজার') || l.contains('sadim') || l.contains('sizar') || l.contains('caesar')) {
      found.add('সাদিম ইসলাম সিজার');
    }
    final isRoni = l.contains('শাহ আলমগীর') || l.contains('রনি') || l.contains('roni') || l.contains('rony');
    if (isRoni) found.add('শাহ আলমগীর রনি');
    if (l.contains('মাহমুদুল') || l.contains('অফিস ইনচার্জ') || l.contains('ইনচার্জ') || l.contains('mahmudul')) {
      found.add('মাহমুদুল হাসান (অফিস ইনচার্জ)');
    }
    if (l.contains('তৌহিদ') || l.contains('তৌহীদ') || l.contains('towhid') || l.contains('touhid')) found.add('তৌহিদ');
    if (l.contains('রাসেল') || l.contains('rasel') || l.contains('russell')) found.add('রাসেল');
    if (l.contains('সোহরাব') || l.contains('sohrab')) found.add('সোহরাব');
    if (!isRoni && (l.contains('আলমগীর') || l.contains('alamgir'))) found.add('আলমগীর');
    if (l.contains('সবাই মিলে') || l.contains('অফিসের সবাই')) found.add('সবাই মিলে');
    return found;
  }

  static String formatLabel(List<String> selected) {
    if (selected.isEmpty) return '';
    if (selected.length == 1 && selected.first == 'সবাই মিলে') return 'সবাই মিলে';
    final clean = selected.where((s) => s != 'সবাই মিলে').toList();
    if (clean.isEmpty) return 'সবাই মিলে';
    if (clean.length == 1) return 'আমি ও ${clean.first}';
    return 'আমি, ${clean.join(', ')}';
  }

  static String appendToItem(String item, List<String> selected) {
    final trimmed = item.trim();
    final label = formatLabel(selected);
    if (label.isEmpty) return trimmed;
    final firstToken = selected.first.split(' ').first;
    if (trimmed.contains(firstToken) || trimmed.contains(label)) return trimmed;
    return '$trimmed ($label)';
  }
}
