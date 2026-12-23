/// Popular University, Metro Station, Medical & Office Hub landmarks across all 8 divisions of Bangladesh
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
    // Rajshahi
    BangladeshLandmark(id: 'ru', labelBn: 'রাজশাহী বিশ্ববিদ্যালয়', labelEn: 'Rajshahi University', category: 'university', districtBn: 'রাজশাহী', areaKeywordBn: 'কাজলা'),
    BangladeshLandmark(id: 'ruet', labelBn: 'রুয়েট (RUET)', labelEn: 'RUET', category: 'university', districtBn: 'রাজশাহী', areaKeywordBn: 'তালাইমারী'),
    BangladeshLandmark(id: 'rmc', labelBn: 'রাজশাহী মেডিকেল', labelEn: 'Rajshahi Medical', category: 'medical', districtBn: 'রাজশাহী', areaKeywordBn: 'লক্ষ্মীপুর'),
    BangladeshLandmark(id: 'rc', labelBn: 'রাজশাহী কলেজ / সাহেব বাজার', labelEn: 'Rajshahi College', category: 'university', districtBn: 'রাজশাহী', areaKeywordBn: 'সাহেব বাজার'),
    BangladeshLandmark(id: 'raj_uposhohor', labelBn: 'উপশহর (রাজশাহী)', labelEn: 'Uposhohor Rajshahi', category: 'office', districtBn: 'রাজশাহী', areaKeywordBn: 'উপশহর'),

    // Dhaka
    BangladeshLandmark(id: 'mirpur10_metro', labelBn: 'মিরপুর ১০ মেট্রো', labelEn: 'Mirpur 10 Metro', category: 'metro', districtBn: 'ঢাকা', areaKeywordBn: 'মিরপুর'),
    BangladeshLandmark(id: 'uttara_metro', labelBn: 'উত্তরা উত্তর মেট্রো', labelEn: 'Uttara North Metro', category: 'metro', districtBn: 'ঢাকা', areaKeywordBn: 'উত্তরা'),
    BangladeshLandmark(id: 'farmgate_metro', labelBn: 'ফার্মগেট মেট্রো', labelEn: 'Farmgate Metro', category: 'metro', districtBn: 'ঢাকা', areaKeywordBn: 'ফার্মগেট'),
    BangladeshLandmark(id: 'agargaon_metro', labelBn: 'আগারগাঁও মেট্রো', labelEn: 'Agargaon Metro', category: 'metro', districtBn: 'ঢাকা', areaKeywordBn: 'আগারগাঁও'),
    BangladeshLandmark(id: 'du_buet', labelBn: 'ঢাকা বিশ্ববিদ্যালয় / বুয়েট', labelEn: 'DU / BUET', category: 'university', districtBn: 'ঢাকা', areaKeywordBn: 'আজিমপুর'),
    BangladeshLandmark(id: 'motijheel_office', labelBn: 'মতিঝিল অফিস হাব', labelEn: 'Motijheel Office Hub', category: 'office', districtBn: 'ঢাকা', areaKeywordBn: 'মতিঝিল'),
    BangladeshLandmark(id: 'gulshan_banani', labelBn: 'গুলশান / বনানী অফিস', labelEn: 'Gulshan / Banani', category: 'office', districtBn: 'ঢাকা', areaKeywordBn: 'বনানী'),
    BangladeshLandmark(id: 'bashundhara_nsu', labelBn: 'বসুন্ধরা / NSU-IUB', labelEn: 'Bashundhara / NSU-IUB', category: 'university', districtBn: 'ঢাকা', areaKeywordBn: 'বসুন্ধরা'),
    BangladeshLandmark(id: 'dhanmondi', labelBn: 'ধানমন্ডি / ২৭ নম্বর', labelEn: 'Dhanmondi', category: 'university', districtBn: 'ঢাকা', areaKeywordBn: 'ধানমন্ডি'),
    BangladeshLandmark(id: 'mohammadpur', labelBn: 'মোহাম্মদপুর', labelEn: 'Mohammadpur', category: 'office', districtBn: 'ঢাকা', areaKeywordBn: 'মোহাম্মদপুর'),
    BangladeshLandmark(id: 'badda_aftabnagar', labelBn: 'আফতাবনগর / EWU', labelEn: 'Aftabnagar / EWU', category: 'university', districtBn: 'ঢাকা', areaKeywordBn: 'আফতাবনগর'),
    BangladeshLandmark(id: 'jnu', labelBn: 'জগন্নাথ বিশ্ববিদ্যালয়', labelEn: 'Jagannath University', category: 'university', districtBn: 'ঢাকা', areaKeywordBn: 'সদরঘাট'),
    BangladeshLandmark(id: 'ju_savar', labelBn: 'জাহাঙ্গীরনগর (সাভার)', labelEn: 'JU Savar', category: 'university', districtBn: 'ঢাকা', areaKeywordBn: 'সাভার'),
    BangladeshLandmark(id: 'dmc', labelBn: 'ঢাকা মেডিকেল', labelEn: 'Dhaka Medical', category: 'medical', districtBn: 'ঢাকা', areaKeywordBn: 'বকশীবাজার'),

    // Chattogram
    BangladeshLandmark(id: 'agrabad_office', labelBn: 'আগ্রাবাদ অফিস (চট্টগ্রাম)', labelEn: 'Agrabad Hub (Ctg)', category: 'office', districtBn: 'চট্টগ্রাম', areaKeywordBn: 'আগ্রাবাদ'),
    BangladeshLandmark(id: 'cu', labelBn: 'চট্টগ্রাম বিশ্ববিদ্যালয়', labelEn: 'Chittagong University', category: 'university', districtBn: 'চট্টগ্রাম', areaKeywordBn: 'হাটহাজারী'),
    BangladeshLandmark(id: 'cuet', labelBn: 'চুয়েট (CUET)', labelEn: 'CUET', category: 'university', districtBn: 'চট্টগ্রাম', areaKeywordBn: 'রাউজান'),
    BangladeshLandmark(id: 'gec_ctg', labelBn: 'জিইসি / নাসিরাবাদ', labelEn: 'GEC / Nasirabad', category: 'office', districtBn: 'চট্টগ্রাম', areaKeywordBn: 'নাসিরাবাদ'),
    BangladeshLandmark(id: 'cmc', labelBn: 'চট্টগ্রাম মেডিকেল', labelEn: 'Chittagong Medical', category: 'medical', districtBn: 'চট্টগ্রাম', areaKeywordBn: 'চকবাজার'),

    // Sylhet
    BangladeshLandmark(id: 'sust', labelBn: 'শাবিপ্রবি (SUST)', labelEn: 'SUST Sylhet', category: 'university', districtBn: 'সিলেট', areaKeywordBn: 'আখালিয়া'),
    BangladeshLandmark(id: 'somc', labelBn: 'ওসমানী মেডিকেল (সিলেট)', labelEn: 'Osmani Medical', category: 'medical', districtBn: 'সিলেট', areaKeywordBn: 'মেডিকেল রোড'),
    BangladeshLandmark(id: 'zindabazar', labelBn: 'জিন্দাবাজার / আম্বরখানা', labelEn: 'Zindabazar Sylhet', category: 'office', districtBn: 'সিলেট', areaKeywordBn: 'আম্বরখানা'),

    // Khulna
    BangladeshLandmark(id: 'kuet', labelBn: 'কুয়েট (KUET)', labelEn: 'KUET Khulna', category: 'university', districtBn: 'খুলনা', areaKeywordBn: 'তেলিগাতি'),
    BangladeshLandmark(id: 'ku', labelBn: 'খুলনা বিশ্ববিদ্যালয়', labelEn: 'Khulna University', category: 'university', districtBn: 'খুলনা', areaKeywordBn: 'গল্লামারী'),
    BangladeshLandmark(id: 'shibbari', labelBn: 'শিববাড়ী / সোনাডাঙ্গা', labelEn: 'Shibbari Khulna', category: 'office', districtBn: 'খুলনা', areaKeywordBn: 'সোনাডাঙ্গা'),

    // Bogura & Rangpur
    BangladeshLandmark(id: 'bogura_satmatha', labelBn: 'সাতমাথা (বগুড়া)', labelEn: 'Satmatha Bogura', category: 'office', districtBn: 'বগুড়া', areaKeywordBn: 'সাতমাথা'),
    BangladeshLandmark(id: 'szmc_bogura', labelBn: 'শজিমেক (বগুড়া মেডিকেল)', labelEn: 'SZMC Bogura', category: 'medical', districtBn: 'বগুড়া', areaKeywordBn: 'সিলিমপুর'),
    BangladeshLandmark(id: 'brur', labelBn: 'বেগম রোকেয়া বিশ্ববিদ্যালয়', labelEn: 'BRUR Rangpur', category: 'university', districtBn: 'রংপুর', areaKeywordBn: 'পার্কের মোড়'),
    BangladeshLandmark(id: 'rpmc', labelBn: 'রংপুর মেডিকেল', labelEn: 'Rangpur Medical', category: 'medical', districtBn: 'রংপুর', areaKeywordBn: 'ধাপ'),
    BangladeshLandmark(id: 'hstu', labelBn: 'হাবিপ্রবি (দিনাজপুর)', labelEn: 'HSTU Dinajpur', category: 'university', districtBn: 'দিনাজপুর', areaKeywordBn: 'বাঁশেরহাট'),

    // Mymensingh, Barishal, Cumilla, Gazipur, Narayanganj, Pabna, Kushtia
    BangladeshLandmark(id: 'bau', labelBn: 'বাকৃবি (ময়মনসিংহ)', labelEn: 'BAU Mymensingh', category: 'university', districtBn: 'ময়মনসিংহ', areaKeywordBn: 'কেওয়াটখালী'),
    BangladeshLandmark(id: 'mmc', labelBn: 'ময়মনসিংহ মেডিকেল', labelEn: 'Mymensingh Medical', category: 'medical', districtBn: 'ময়মনসিংহ', areaKeywordBn: 'চরপাড়া'),
    BangladeshLandmark(id: 'bu', labelBn: 'বরিশাল বিশ্ববিদ্যালয়', labelEn: 'Barishal University', category: 'university', districtBn: 'বরিশাল', areaKeywordBn: 'কর্ণকাঠী'),
    BangladeshLandmark(id: 'sbmc', labelBn: 'শের-ই-বাংলা মেডিকেল', labelEn: 'SBMC Barishal', category: 'medical', districtBn: 'বরিশাল', areaKeywordBn: 'আলেকান্দা'),
    BangladeshLandmark(id: 'cou', labelBn: 'কুমিল্লা বিশ্ববিদ্যালয়', labelEn: 'Comilla University', category: 'university', districtBn: 'কুমিল্লা', areaKeywordBn: 'কোটবাড়ী'),
    BangladeshLandmark(id: 'duet', labelBn: 'ডুয়েট (গাজীপুর)', labelEn: 'DUET Gazipur', category: 'university', districtBn: 'গাজীপুর', areaKeywordBn: 'শিমুলতলী'),
    BangladeshLandmark(id: 'chashara', labelBn: 'চাষাড়া (নারায়ণগঞ্জ)', labelEn: 'Chashara Narayanganj', category: 'office', districtBn: 'নারায়ণগঞ্জ', areaKeywordBn: 'চাষাড়া'),
    BangladeshLandmark(id: 'pust', labelBn: 'পাবিপ্রবি (পাবনা)', labelEn: 'PUST Pabna', category: 'university', districtBn: 'পাবনা', areaKeywordBn: 'রাজাপুর'),
    BangladeshLandmark(id: 'iu_kushtia', labelBn: 'ইসলামী বিশ্ববিদ্যালয় (কুষ্টিয়া)', labelEn: 'IU Kushtia', category: 'university', districtBn: 'কুষ্টিয়া', areaKeywordBn: 'শান্তিডাঙ্গা'),
    BangladeshLandmark(id: 'just', labelBn: 'যবিপ্রবি (যশোর)', labelEn: 'JUST Jashore', category: 'university', districtBn: 'যশোর', areaKeywordBn: 'চূড়ামনকাঠি'),
    BangladeshLandmark(id: 'mbstu', labelBn: 'মাভাবিপ্রবি (টাঙ্গাইল)', labelEn: 'MBSTU Tangail', category: 'university', districtBn: 'টাঙ্গাইল', areaKeywordBn: 'সন্তোষ'),
    BangladeshLandmark(id: 'nstu', labelBn: 'নোবিপ্রবি (নোয়াখালী)', labelEn: 'NSTU Noakhali', category: 'university', districtBn: 'নোয়াখালী', areaKeywordBn: 'মাইজদী'),
    BangladeshLandmark(id: 'coxs_kolatoli', labelBn: 'কলাতলী (কক্সবাজার)', labelEn: 'Kolatoli Coxs Bazar', category: 'office', districtBn: 'কক্সবাজার', areaKeywordBn: 'কলাতলী'),
  ];
}
