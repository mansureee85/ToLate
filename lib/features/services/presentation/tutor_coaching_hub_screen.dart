import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/app_colors.dart';
import '../../../app/app_text_styles.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/media/app_image_helper.dart';
import '../../../core/media/media_picker.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/widgets/app_labeled_field.dart';
import '../../../core/widgets/voice_input_sheet.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../data/repositories/tutor_coaching_repository.dart';

/// Page 1: Tutor & Coaching Center Directory + Parent/Student Reviews Hub.
class TutorCoachingHubScreen extends StatefulWidget {
  const TutorCoachingHubScreen({super.key});

  @override
  State<TutorCoachingHubScreen> createState() => _TutorCoachingHubScreenState();
}

class _TutorCoachingHubScreenState extends State<TutorCoachingHubScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedSubject = 'সব';
  bool _onlyTopRated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TutorCoachingRepository>().ensureInitialized();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _voiceSearch() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('টিউটর বা কোচিং খুঁজুন', 'Search Tutor or Coaching'),
      exampleHint: context.trRead(
        'বিষয়, এলাকা বা কোচিংয়ের নাম বলুন (যেমন: গণিত টিউটর রাজশাহী)',
        'Speak subject, area or coaching name',
      ),
      fieldHint: 'Bangladesh home tutor subject or coaching center search',
      samplePhrases: const [
        'গণিত হোম টিউটর লক্ষ্মীপুর',
        'পদার্থবিজ্ঞান কোচিং সাহেব বাজার',
      ],
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() => _searchCtrl.text = spoken.trim());
    }
  }

  List<TutorCoachingListing> _filter(List<TutorCoachingListing> source) {
    final q = _searchCtrl.text.trim().toLowerCase();
    return source.where((l) {
      if (_onlyTopRated && l.averageRating < 4.5) return false;
      if (_selectedSubject != 'সব' && !l.subjects.contains(_selectedSubject)) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay =
            '${l.name} ${l.qualificationOrTagline} ${l.area} ${l.district} ${l.subjects.join(' ')} ${l.teachers.join(' ')}'
                .toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  void _openAddListingSheet() {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => const _PostTutorCoachingSheet(),
    );
  }

  void _openReviewSheet(TutorCoachingListing listing) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: context.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _WriteTutorReviewSheet(listing: listing),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<TutorCoachingRepository>();
    final tutors = _filter(repo.tutors);
    final coachings = _filter(repo.coachings);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: context.scaffoldBg,
        appBar: AppBar(
          foregroundColor: Colors.white,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF3730A3), Color(0xFF4F46E5), Color(0xFF6366F1)],
              ),
            ),
          ),
          title: Text(
            context.tr('টিউশন ও কোচিং হাব', 'Tutor & Coaching Hub'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: SizedBox(
                  height: 34,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: const Color(0xFF111827),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: Text(
                      context.tr('বিজ্ঞাপন দিন', 'Post Ad'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                    onPressed: _openAddListingSheet,
                  ),
                ),
              ),
            ),
          ],
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: const Color(0xFFF59E0B),
            indicatorWeight: 3,
            labelStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
            tabs: [
              Tab(text: context.tr('হোম টিউটর (${tutors.length})', 'Home Tutors (${tutors.length})')),
              Tab(text: context.tr('কোচিং সেন্টার (${coachings.length})', 'Coachings (${coachings.length})')),
            ],
          ),
        ),
        body: Column(
          children: [
            // Search & Filter Bar
            Container(
              color: context.cardBg,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                children: [
                  SizedBox(
                    height: 46,
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      style: TextStyle(fontSize: 13.5, color: context.textPrimary),
                      decoration: InputDecoration(
                        hintText: context.tr(
                          'বিষয়, এলাকা, টিচার বা কোচিংয়ের নাম খুঁজুন...',
                          'Search subject, area, tutor or coaching...',
                        ),
                        hintStyle: TextStyle(fontSize: 13, color: context.textMuted),
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_searchCtrl.text.isNotEmpty)
                              IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () => setState(() => _searchCtrl.clear()),
                              ),
                            IconButton(
                              icon: const Icon(Icons.mic_rounded, color: AppColors.accent, size: 20),
                              onPressed: _voiceSearch,
                            ),
                          ],
                        ),
                        filled: true,
                        fillColor: context.subtleBg,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: context.borderCol),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: context.borderCol),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ...['সব', ...TutorCoachingRepository.subjectOptions].map((sub) {
                          final selected = _selectedSubject == sub;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              visualDensity: VisualDensity.compact,
                              selected: selected,
                              selectedColor: const Color(0xFFEEF2FF),
                              label: Text(
                                sub,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected ? const Color(0xFF4F46E5) : context.textSecondary,
                                ),
                              ),
                              onSelected: (_) => setState(() => _selectedSubject = sub),
                            ),
                          );
                        }),
                        FilterChip(
                          visualDensity: VisualDensity.compact,
                          selected: _onlyTopRated,
                          selectedColor: const Color(0xFFFEF3C7),
                          label: Text(
                            context.tr('★ ৪.৫+', '★ 4.5+'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _onlyTopRated ? const Color(0xFFB45309) : context.textSecondary,
                            ),
                          ),
                          onSelected: (v) => setState(() => _onlyTopRated = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  _buildListingList(tutors, isCoaching: false),
                  _buildListingList(coachings, isCoaching: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingList(List<TutorCoachingListing> items, {required bool isCoaching}) {
    if (items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isCoaching ? Icons.apartment_rounded : Icons.school_rounded,
                size: 54,
                color: context.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                isCoaching
                    ? context.tr('এখনো কোনো কোচিং সেন্টার যুক্ত হয়নি', 'No Coaching Centers yet')
                    : context.tr('এখনো কোনো হোম টিউটর যুক্ত হয়নি', 'No Home Tutors yet'),
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: context.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                context.tr(
                  'আপনার পরিচিত টিউশন টিচার বা কোচিং সেন্টারের বিজ্ঞাপন দিন এবং অভিভাবক ও স্টুডেন্টদের রিভিউ শেয়ার করুন।',
                  'Post a home tutor or coaching center listing and share honest parent & student reviews.',
                ),
                style: AppTextStyles.bodySmall.copyWith(color: context.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(context.tr('প্রথম বিজ্ঞাপন দিন', 'Post First Ad')),
                onPressed: _openAddListingSheet,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 28),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (ctx, i) => _buildCard(items[i]),
    );
  }

  Widget _buildCard(TutorCoachingListing item) {
    final photoProvider = AppImageHelper.provider(item.photoUrl);
    final ratingStr = item.reviews.isEmpty
        ? context.tr('নতুন', 'New')
        : '★ ${item.averageRating.toStringAsFixed(1)} (${item.reviews.length})';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderCol),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: const Color(0xFFEEF2FF),
                backgroundImage: photoProvider,
                child: photoProvider == null
                    ? Icon(
                        item.type == 'coaching'
                            ? Icons.apartment_rounded
                            : Icons.person_rounded,
                        color: const Color(0xFF4F46E5),
                        size: 26,
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                        if (item.isVerified)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.verified_rounded, color: AppColors.verifiedBadge, size: 16),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.qualificationOrTagline,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: context.textSecondary),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            ratingStr,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB45309),
                            ),
                          ),
                        ),
                        if (item.area.isNotEmpty)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.location_on_outlined, size: 13, color: context.textMuted),
                              const SizedBox(width: 2),
                              Text(
                                '${item.area}${item.district.isNotEmpty ? ', ${item.district}' : ''}',
                                style: TextStyle(fontSize: 11.5, color: context.textSecondary),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (item.subjects.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.subjects.take(5).map((s) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: context.subtleBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    s,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
          if (item.feeRange.isNotEmpty || item.classesRange.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              [
                if (item.classesRange.isNotEmpty) 'শ্রেণি: ${item.classesRange}',
                if (item.feeRange.isNotEmpty) 'ফি: ${item.feeRange}',
              ].join('  •  '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.primaryLabel,
              ),
            ),
          ],
          const SizedBox(height: 12),
          // 3 Balanced Action Buttons (Zero Overflow)
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF4F46E5),
                      side: const BorderSide(color: Color(0xFF4F46E5)),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TutorCoachingDetailsScreen(listingId: item.id),
                        ),
                      );
                    },
                    child: Text(
                      context.tr('বিস্তারিত', 'Details'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFEF3C7),
                      foregroundColor: const Color(0xFFB45309),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => _openReviewSheet(item),
                    child: Text(
                      context.tr('★ রিভিউ দিন', '★ Review'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 38,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    icon: const Icon(Icons.call_rounded, size: 15),
                    label: Text(
                      context.tr('কল', 'Call'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    onPressed: () {
                      if (item.phone.trim().isNotEmpty) {
                        launchUrl(Uri(scheme: 'tel', path: item.phone.trim()));
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Page 2: Detailed Tutor / Coaching Profile + Parent & Student Reviews Screen.
class TutorCoachingDetailsScreen extends StatefulWidget {
  final String listingId;

  const TutorCoachingDetailsScreen({super.key, required this.listingId});

  @override
  State<TutorCoachingDetailsScreen> createState() =>
      _TutorCoachingDetailsScreenState();
}

class _TutorCoachingDetailsScreenState
    extends State<TutorCoachingDetailsScreen> {
  String _reviewFilter = 'all'; // 'all' | 'parent' | 'student'

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<TutorCoachingRepository>();
    final item = repo.getById(widget.listingId);
    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.tr('বিস্তারিত', 'Details'))),
        body: Center(child: Text(context.tr('তথ্য পাওয়া যায়নি', 'Not found'))),
      );
    }

    final filteredReviews = _reviewFilter == 'all'
        ? item.reviews
        : item.reviews.where((r) => r.reviewerType == _reviewFilter).toList();
    final photoProvider = AppImageHelper.provider(item.photoUrl);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF312E81), Color(0xFF4F46E5)],
            ),
          ),
        ),
        title: Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
        children: [
          // Top Profile Banner Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF312E81), Color(0xFF4F46E5)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white24,
                  backgroundImage: photoProvider,
                  child: photoProvider == null
                      ? Icon(
                          item.type == 'coaching'
                              ? Icons.apartment_rounded
                              : Icons.person_rounded,
                          color: Colors.white,
                          size: 34,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.qualificationOrTagline,
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          item.reviews.isEmpty
                              ? context.tr('এখনো রিভিউ নেই', 'No reviews yet')
                              : '★ ${item.averageRating.toStringAsFixed(1)} / 5.0  (${item.reviews.length} রিভিউ)',
                          style: const TextStyle(
                            color: Color(0xFF111827),
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Details Info Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderCol),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('বিস্তারিত তথ্য', 'Information'),
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: context.textPrimary),
                ),
                const SizedBox(height: 10),
                _infoRow(Icons.location_on_outlined, 'এলাকা', '${item.area}, ${item.district}'),
                if (item.address.isNotEmpty)
                  _infoRow(Icons.map_outlined, 'ঠিকানা', item.address),
                if (item.classesRange.isNotEmpty)
                  _infoRow(Icons.class_outlined, 'শ্রেণি', item.classesRange),
                if (item.feeRange.isNotEmpty)
                  _infoRow(Icons.payments_outlined, 'সম্মানী / ফি', item.feeRange),
                if (item.phone.isNotEmpty)
                  _infoRow(Icons.phone_outlined, 'যোগাযোগ', item.phone),
                if (item.subjects.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: item.subjects.map((s) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          s,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4F46E5),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    item.description,
                    style: TextStyle(fontSize: 13, height: 1.45, color: context.textSecondary),
                  ),
                ],
              ],
            ),
          ),

          // Coaching Teachers Section
          if (item.teachers.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: context.borderCol),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('কোচিংয়ের প্রধান শিক্ষকবৃন্দ', 'Key Coaching Teachers'),
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: context.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  ...item.teachers.map(
                    (t) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Icon(Icons.person_pin_rounded, size: 18, color: Color(0xFF4F46E5)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: context.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Reviews Header + Filter Chips
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('অভিভাবক ও স্টুডেন্ট রিভিউ (${item.reviews.length})', 'Parent & Student Reviews (${item.reviews.length})'),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                selected: _reviewFilter == 'all',
                label: Text(context.tr('সব', 'All')),
                onSelected: (_) => setState(() => _reviewFilter = 'all'),
              ),
              ChoiceChip(
                selected: _reviewFilter == 'parent',
                selectedColor: const Color(0xFFDCFCE7),
                label: Text(context.tr('অভিভাবক', 'Parents')),
                onSelected: (_) => setState(() => _reviewFilter = 'parent'),
              ),
              ChoiceChip(
                selected: _reviewFilter == 'student',
                selectedColor: const Color(0xFFDBEAFE),
                label: Text(context.tr('শিক্ষার্থী', 'Students')),
                onSelected: (_) => setState(() => _reviewFilter = 'student'),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (filteredReviews.isEmpty)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.borderCol),
              ),
              child: Text(
                context.tr('এখনো কোনো রিভিউ দেওয়া হয়নি। প্রথম রিভিউটি আপনিই দিন!', 'No reviews yet. Be the first to review!'),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.textSecondary),
              ),
            )
          else
            ...filteredReviews.map((rev) {
              final isParent = rev.reviewerType == 'parent';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: context.borderCol),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rev.reviewerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: isParent ? const Color(0xFFDCFCE7) : const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isParent ? 'অভিভাবক' : 'শিক্ষার্থী',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isParent ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        ...List.generate(
                          5,
                          (s) => Icon(
                            s < rev.rating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                            color: const Color(0xFFF59E0B),
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${rev.createdAt.day}/${rev.createdAt.month}/${rev.createdAt.year}',
                          style: TextStyle(fontSize: 11, color: context.textMuted),
                        ),
                      ],
                    ),
                    if (rev.favoriteTeacher.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'সেরা টিচার: ${rev.favoriteTeacher}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                    if (rev.tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: rev.tags
                            .map((t) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: context.subtleBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(t, style: TextStyle(fontSize: 10.5, color: context.textSecondary)),
                                ))
                            .toList(),
                      ),
                    ],
                    if (rev.comment.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        rev.comment,
                        style: TextStyle(fontSize: 13, height: 1.45, color: context.textPrimary),
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: context.cardBg,
            border: Border(top: BorderSide(color: context.borderCol)),
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: const Color(0xFF111827),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.rate_review_rounded, size: 18),
                    label: Text(
                      context.tr('রিভিউ লিখুন', 'Write Review'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    onPressed: () {
                      showModalBottomSheet<void>(
                        context: context,
                        useRootNavigator: true,
                        isScrollControlled: true,
                        backgroundColor: context.cardBg,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
                        ),
                        builder: (_) => _WriteTutorReviewSheet(listing: item),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(
                      context.tr('কল করুন', 'Call Now'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    onPressed: () {
                      if (item.phone.trim().isNotEmpty) {
                        launchUrl(Uri(scheme: 'tel', path: item.phone.trim()));
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: const Color(0xFF4F46E5)),
          const SizedBox(width: 8),
          Text('$label: ', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textSecondary)),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: context.textPrimary)),
          ),
        ],
      ),
    );
  }
}

/// Page 3: Write Review Sheet (Parent or Student + Specific Coaching Teacher + Voice Input).
class _WriteTutorReviewSheet extends StatefulWidget {
  final TutorCoachingListing listing;

  const _WriteTutorReviewSheet({required this.listing});

  @override
  State<_WriteTutorReviewSheet> createState() => _WriteTutorReviewSheetState();
}

class _WriteTutorReviewSheetState extends State<_WriteTutorReviewSheet> {
  final _commentCtrl = TextEditingController();
  final _favTeacherCtrl = TextEditingController();
  String _reviewerType = 'parent';
  double _rating = 5.0;
  final Set<String> _selectedTags = {};
  bool _isSaving = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    _favTeacherCtrl.dispose();
    super.dispose();
  }

  Future<void> _dictateReview() async {
    final spoken = await VoiceInputSheet.dictateText(
      context,
      title: context.trRead('রিভিউ মুখে বলুন', 'Speak Your Review'),
      exampleHint: context.trRead('টিচার বা কোচিং সম্পর্কে আপনার অভিজ্ঞতা বলুন', 'Share your experience'),
      fieldHint: 'Bangla parent or student review of a tutor or coaching center',
      samplePhrases: const [
        'রফিক স্যার পদার্থবিজ্ঞান খুব সুন্দর করে বোঝান এবং নিয়মিত পরীক্ষা নেন',
      ],
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() => _commentCtrl.text = spoken.trim());
    }
  }

  Future<void> _submit() async {
    if (_commentCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead('অনুগ্রহ করে সংক্ষিপ্ত মতামত লিখুন।', 'Please write a short review.')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final user = context.read<AuthRepository>().currentUser;
    setState(() => _isSaving = true);
    try {
      await context.read<TutorCoachingRepository>().addReview(
            listingId: widget.listing.id,
            reviewerUid: user?.id ?? 'guest',
            reviewerName: user?.displayName ?? (_reviewerType == 'parent' ? 'অভিভাবক' : 'শিক্ষার্থী'),
            reviewerType: _reviewerType,
            rating: _rating,
            favoriteTeacher: _favTeacherCtrl.text,
            tags: _selectedTags.toList(),
            comment: _commentCtrl.text,
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead('আপনার রিভিউ প্রকাশ হয়েছে!', 'Review published!')),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(context).viewInsets.bottom + 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${widget.listing.name} — রিভিউ দিন',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textPrimary),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'parent',
                  icon: const Icon(Icons.family_restroom_rounded, size: 17),
                  label: Text(context.tr('আমি অভিভাবক', 'I am a Parent')),
                ),
                ButtonSegment(
                  value: 'student',
                  icon: const Icon(Icons.school_rounded, size: 17),
                  label: Text(context.tr('আমি শিক্ষার্থী', 'I am a Student')),
                ),
              ],
              selected: {_reviewerType},
              onSelectionChanged: (s) => setState(() => _reviewerType = s.first),
            ),
            const SizedBox(height: 14),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (i) {
                  final val = i + 1.0;
                  return IconButton(
                    iconSize: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    icon: Icon(
                      val <= _rating ? Icons.star_rounded : Icons.star_border_rounded,
                      color: const Color(0xFFF59E0B),
                    ),
                    onPressed: () => setState(() => _rating = val),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: TutorCoachingRepository.reviewTagOptions.map((tag) {
                final selected = _selectedTags.contains(tag);
                return FilterChip(
                  visualDensity: VisualDensity.compact,
                  selected: selected,
                  selectedColor: const Color(0xFFEEF2FF),
                  label: Text(tag, style: const TextStyle(fontSize: 11.5)),
                  onSelected: (v) => setState(() {
                    if (v) {
                      _selectedTags.add(tag);
                    } else {
                      _selectedTags.remove(tag);
                    }
                  }),
                );
              }).toList(),
            ),
            if (widget.listing.type == 'coaching') ...[
              const SizedBox(height: 12),
              AppLabeledField(
                label: context.tr('কোন টিচার সবচেয়ে ভালো পড়ান? (ঐচ্ছিক)', 'Best Teacher in this Coaching (Optional)'),
                child: TextField(
                  controller: _favTeacherCtrl,
                  decoration: AppLabeledField.decoration(hint: 'যেমন: রফিক স্যার (ফিজিক্স)'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            AppLabeledField(
              label: context.tr('আপনার বিস্তারিত মতামত', 'Your Detailed Review'),
              child: TextField(
                controller: _commentCtrl,
                maxLines: 3,
                decoration: AppLabeledField.decoration(
                  hint: context.tr('পড়ানোর মান, সময়ানুবর্তিতা ও অভিজ্ঞতা লিখুন...', 'Write about teaching quality...'),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.mic_rounded, color: AppColors.accent),
                    onPressed: _dictateReview,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        context.tr('রিভিউ প্রকাশ করুন', 'Publish Review'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Page 4: Post New Home Tutor or Coaching Center Ad Sheet.
class _PostTutorCoachingSheet extends StatefulWidget {
  const _PostTutorCoachingSheet();

  @override
  State<_PostTutorCoachingSheet> createState() => _PostTutorCoachingSheetState();
}

class _PostTutorCoachingSheetState extends State<_PostTutorCoachingSheet> {
  final _nameCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _districtCtrl = TextEditingController(text: 'রাজশাহী');
  final _addressCtrl = TextEditingController();
  final _classesCtrl = TextEditingController();
  final _feeCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _teacherInputCtrl = TextEditingController();
  final MediaPicker _mediaPicker = getPlatformMediaPicker();

  String _type = 'tutor';
  final Set<String> _selectedSubjects = {'গণিত'};
  final List<String> _teachers = [];
  String? _photoUrl;
  bool _isUploading = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _areaCtrl.dispose();
    _districtCtrl.dispose();
    _addressCtrl.dispose();
    _classesCtrl.dispose();
    _feeCtrl.dispose();
    _phoneCtrl.dispose();
    _descCtrl.dispose();
    _teacherInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final picked = await _mediaPicker.pickImage(
        source: MediaSourceType.gallery,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 82,
      );
      if (picked == null || !mounted) return;
      setState(() => _isUploading = true);
      final url = await CloudinaryService.uploadImageBytes(
        bytes: picked.bytes,
        folder: 'tolate/tutors',
        fileName: 'tutor_${DateTime.now().millisecondsSinceEpoch}.jpg',
      );
      if (mounted) {
        setState(() {
          _photoUrl = url;
          _isUploading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.trRead('নাম ও মোবাইল নম্বর অবশ্যই দিন।', 'Please enter name and phone number.')),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    final user = context.read<AuthRepository>().currentUser;
    setState(() => _isSaving = true);
    try {
      await context.read<TutorCoachingRepository>().addListing(
            type: _type,
            name: _nameCtrl.text,
            qualificationOrTagline: _taglineCtrl.text,
            area: _areaCtrl.text,
            district: _districtCtrl.text,
            address: _addressCtrl.text,
            subjects: _selectedSubjects.toList(),
            classesRange: _classesCtrl.text,
            feeRange: _feeCtrl.text,
            phone: _phoneCtrl.text,
            photoUrl: _photoUrl,
            teachers: _type == 'coaching' ? _teachers : const [],
            description: _descCtrl.text,
            createdByUid: user?.id ?? 'guest',
          );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.trRead('বিজ্ঞাপন সফলভাবে প্রকাশ হয়েছে!', 'Listing published!')),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(context).viewInsets.bottom + 18),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('টিউশন টিচার বা কোচিং বিজ্ঞাপন দিন', 'Post Tutor or Coaching Ad'),
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textPrimary),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'tutor',
                  icon: const Icon(Icons.person_rounded, size: 17),
                  label: Text(context.tr('হোম টিউটর', 'Home Tutor')),
                ),
                ButtonSegment(
                  value: 'coaching',
                  icon: const Icon(Icons.apartment_rounded, size: 17),
                  label: Text(context.tr('কোচিং সেন্টার', 'Coaching Center')),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  icon: _isUploading
                      ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.add_a_photo_outlined, size: 17),
                  label: Text(_type == 'coaching' ? 'কোচিং লোগো / ছবি' : 'টিচারের ছবি'),
                  onPressed: _isUploading ? null : _pickPhoto,
                ),
                if (_photoUrl != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle_rounded, color: AppColors.success),
                ],
              ],
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: _type == 'coaching' ? 'কোচিং সেন্টারের নাম' : 'টিউটরের নাম',
              child: TextField(
                controller: _nameCtrl,
                decoration: AppLabeledField.decoration(
                  hint: _type == 'coaching' ? 'যেমন: উদয়ন একাডেমিক কোচিং' : 'যেমন: মোঃ তানভীর হাসান',
                ),
              ),
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: _type == 'coaching' ? 'স্লোগান / বিশেষত্ব' : 'শিক্ষাগত যোগ্যতা ও অভিজ্ঞতা',
              child: TextField(
                controller: _taglineCtrl,
                decoration: AppLabeledField.decoration(
                  hint: _type == 'coaching' ? 'যেমন: SSC, HSC ও মেডিকেল ভর্তি প্রস্তুতি' : 'যেমন: RUET CSE • ৪ বছর অভিজ্ঞতা',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppLabeledField(
                    label: 'এলাকা',
                    child: TextField(
                      controller: _areaCtrl,
                      decoration: AppLabeledField.decoration(hint: 'যেমন: সাহেব বাজার'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppLabeledField(
                    label: 'জেলা',
                    child: TextField(
                      controller: _districtCtrl,
                      decoration: AppLabeledField.decoration(hint: 'রাজশাহী'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text('বিষয়সমূহ নির্বাচন করুন', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textPrimary)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: TutorCoachingRepository.subjectOptions.map((s) {
                final selected = _selectedSubjects.contains(s);
                return FilterChip(
                  visualDensity: VisualDensity.compact,
                  selected: selected,
                  selectedColor: const Color(0xFFEEF2FF),
                  label: Text(s, style: const TextStyle(fontSize: 11.5)),
                  onSelected: (v) => setState(() {
                    if (v) {
                      _selectedSubjects.add(s);
                    } else if (_selectedSubjects.length > 1) {
                      _selectedSubjects.remove(s);
                    }
                  }),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppLabeledField(
                    label: 'শ্রেণি (ঐচ্ছিক)',
                    child: TextField(
                      controller: _classesCtrl,
                      decoration: AppLabeledField.decoration(hint: '৯ম - ১২শ'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppLabeledField(
                    label: 'মাসিক ফি (ঐচ্ছিক)',
                    child: TextField(
                      controller: _feeCtrl,
                      decoration: AppLabeledField.decoration(hint: '৳৩০০০ - ৳৫০০০'),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppLabeledField(
              label: 'যোগাযোগের মোবাইল নম্বর',
              child: TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: AppLabeledField.decoration(hint: '017XXXXXXXX'),
              ),
            ),
            if (_type == 'coaching') ...[
              const SizedBox(height: 10),
              AppLabeledField(
                label: 'কোচিংয়ের প্রধান শিক্ষকদের নাম (ঐচ্ছিক)',
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _teacherInputCtrl,
                        decoration: AppLabeledField.decoration(hint: 'যেমন: রফিক স্যার (ফিজিক্স)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: const Color(0xFF4F46E5)),
                      icon: const Icon(Icons.add_rounded, color: Colors.white),
                      onPressed: () {
                        final t = _teacherInputCtrl.text.trim();
                        if (t.isNotEmpty) {
                          setState(() {
                            _teachers.add(t);
                            _teacherInputCtrl.clear();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              if (_teachers.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _teachers
                      .map((t) => Chip(
                            label: Text(t, style: const TextStyle(fontSize: 11.5)),
                            onDeleted: () => setState(() => _teachers.remove(t)),
                          ))
                      .toList(),
                ),
              ],
            ],
            const SizedBox(height: 10),
            AppLabeledField(
              label: 'বিস্তারিত বিবরণ (ঐচ্ছিক)',
              child: TextField(
                controller: _descCtrl,
                maxLines: 2,
                decoration: AppLabeledField.decoration(hint: 'ব্যাচের সময়সূচি বা পড়ানোর ধরন...'),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(
                        context.tr('বিজ্ঞাপন প্রকাশ করুন', 'Publish Listing'),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
