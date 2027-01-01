import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/app_colors.dart';
import '../../../data/repositories/hospital_wayfinder_repository.dart';

/// Admin Verification Queue for community-submitted Hospital Wards & Routes.
class AdminHospitalQueueScreen extends StatefulWidget {
  const AdminHospitalQueueScreen({super.key});

  @override
  State<AdminHospitalQueueScreen> createState() =>
      _AdminHospitalQueueScreenState();
}

class _AdminHospitalQueueScreenState extends State<AdminHospitalQueueScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<HospitalWayfinderRepository>().ensureInitialized();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<HospitalWayfinderRepository>();
    final pending = repo.pendingContributions;
    final all = repo.allContributions;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'হাসপাতাল তথ্য যাচাই কিউ (${pending.length} পেন্ডিং)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: context.textPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            'ইউজারদের পাঠানো ওয়ার্ড, ইমার্জেন্সি ও পথের তথ্য যাচাই করে ১ ক্লিকে লাইভ ডিরেক্টরিতে যুক্ত করুন।',
            style: TextStyle(fontSize: 12.5, color: context.textSecondary),
          ),
          const SizedBox(height: 16),
          if (all.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: context.borderCol),
              ),
              child: const Center(
                child: Text('এখনো কোনো ইউজার-সাবমিটেড হাসপাতাল তথ্য আসেনি।'),
              ),
            )
          else
            ...all.map((c) {
              final isPending = c.status == 'pending';
              final isApproved = c.status == 'approved';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isPending ? const Color(0xFFF59E0B) : context.borderCol,
                    width: isPending ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${c.place.name} (${c.place.floorLabel})',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5, color: context.textPrimary),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isPending
                                ? const Color(0xFFFEF3C7)
                                : isApproved
                                    ? const Color(0xFFDCFCE7)
                                    : const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isPending ? 'পেন্ডিং' : (isApproved ? 'অ্যাপ্রুভড' : 'বাতিল'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isPending
                                  ? const Color(0xFFB45309)
                                  : isApproved
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFFDC2626),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${c.place.hospitalName} • ${c.place.building} • শুরু: ${c.place.startGate}',
                      style: TextStyle(fontSize: 12, color: context.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'পাঠিয়েছেন: ${c.submittedByName}${c.submittedByPhone.isNotEmpty ? ' (${c.submittedByPhone})' : ''}',
                      style: TextStyle(fontSize: 11.5, color: context.textMuted),
                    ),
                    const SizedBox(height: 8),
                    ...c.place.steps.asMap().entries.map(
                          (e) => Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              '${e.key + 1}. ${e.value.instruction}',
                              style: TextStyle(fontSize: 12.5, color: context.textPrimary),
                            ),
                          ),
                        ),
                    if (isPending) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF10B981)),
                              icon: const Icon(Icons.check_rounded, size: 17),
                              label: const Text('অ্যাপ্রুভ ও লাইভ'),
                              onPressed: () async {
                                await repo.approveContribution(c.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('তথ্যটি লাইভ ডিরেক্টরিতে যুক্ত হয়েছে!'),
                                      backgroundColor: AppColors.success,
                                    ),
                                  );
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                                side: const BorderSide(color: Color(0xFFEF4444)),
                              ),
                              icon: const Icon(Icons.close_rounded, size: 17),
                              label: const Text('বাতিল'),
                              onPressed: () => repo.rejectContribution(c.id),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
