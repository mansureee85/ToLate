/// Popular University, Metro Station, Medical & Office Hub landmarks in Bangladesh
/// for 1-tap proximity-style property search.
class BangladeshLandmark {
  final String id;
  final String labelBn;
  final String labelEn;
  final String category; // university, metro, office, medical
  final String districtBn;
  final String areaKeywordBn;

  const BangladeshLandmark({
    required this.id,
    required this.labelBn,
    required this.labelEn,
    required this.category,
    required this.districtBn,
    required this.areaKeywordBn,
  });
}

class BangladeshLandmarksData {
  static const List<BangladeshLandmark> popularLandmarks = [
    BangladeshLandmark(
      id: 'ru',
      labelBn: 'রাজশাহী বিশ্ববিদ্যালয়',
      labelEn: 'Rajshahi University',
      category: 'university',
      districtBn: 'রাজশাহী',
      areaKeywordBn: 'কাজলা',
    ),
    BangladeshLandmark(
      id: 'ruet',
      labelBn: 'রুয়েট (RUET)',
      labelEn: 'RUET',
      category: 'university',
      districtBn: 'রাজশাহী',
      areaKeywordBn: 'তালাইমারী',
    ),
    BangladeshLandmark(
      id: 'rmc',
      labelBn: 'রাজশাহী মেডিকেল',
      labelEn: 'Rajshahi Medical',
      category: 'medical',
      districtBn: 'রাজশাহী',
      areaKeywordBn: 'লক্ষ্মীপুর',
    ),
    BangladeshLandmark(
      id: 'mirpur10_metro',
      labelBn: 'মিরপুর ১০ মেট্রো',
      labelEn: 'Mirpur 10 Metro',
      category: 'metro',
      districtBn: 'ঢাকা',
      areaKeywordBn: 'মিরপুর',
    ),
    BangladeshLandmark(
      id: 'uttara_metro',
      labelBn: 'উত্তরা মেট্রো স্টেশন',
      labelEn: 'Uttara Metro Station',
      category: 'metro',
      districtBn: 'ঢাকা',
      areaKeywordBn: 'উত্তরা',
    ),
    BangladeshLandmark(
      id: 'farmgate_metro',
      labelBn: 'ফার্মগেট মেট্রো',
      labelEn: 'Farmgate Metro',
      category: 'metro',
      districtBn: 'ঢাকা',
      areaKeywordBn: 'ফার্মগেট',
    ),
    BangladeshLandmark(
      id: 'du_buet',
      labelBn: 'ঢাকা বিশ্ববিদ্যালয় / বুয়েট',
      labelEn: 'DU / BUET',
      category: 'university',
      districtBn: 'ঢাকা',
      areaKeywordBn: 'আজিমপুর',
    ),
    BangladeshLandmark(
      id: 'motijheel_office',
      labelBn: 'মতিঝিল অফিস এলাকা',
      labelEn: 'Motijheel Office Hub',
      category: 'office',
      districtBn: 'ঢাকা',
      areaKeywordBn: 'মতিঝিল',
    ),
    BangladeshLandmark(
      id: 'bashundhara_nsu',
      labelBn: 'বসুন্ধরা / NSU-IUB',
      labelEn: 'Bashundhara / NSU-IUB',
      category: 'university',
      districtBn: 'ঢাকা',
      areaKeywordBn: 'বসুন্ধরা',
    ),
    BangladeshLandmark(
      id: 'sust',
      labelBn: 'শাবিপ্রবি (SUST)',
      labelEn: 'SUST Sylhet',
      category: 'university',
      districtBn: 'সিলেট',
      areaKeywordBn: 'আখালিয়া',
    ),
    BangladeshLandmark(
      id: 'agrabad_office',
      labelBn: 'আগ্রাবাদ অফিস (চট্টগ্রাম)',
      labelEn: 'Agrabad Hub (Ctg)',
      category: 'office',
      districtBn: 'চট্টগ্রাম',
      areaKeywordBn: 'আগ্রাবাদ',
    ),
    BangladeshLandmark(
      id: 'kuet',
      labelBn: 'কুয়েট (KUET)',
      labelEn: 'KUET Khulna',
      category: 'university',
      districtBn: 'খুলনা',
      areaKeywordBn: 'তেলিগাতি',
    ),
  ];
}
