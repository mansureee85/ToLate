import 'package:flutter/material.dart';
import '../../../shared/models/transaction_model.dart';
import '../../../shared/enums/transaction_type.dart';
import '../../ai/voice/voice_split_parser.dart';
import 'profile_time_filter.dart';

class ProfileExpenseFilterHelper {
  static List<TransactionModel> filterExpenses({
    required List<TransactionModel> allTransactions,
    required String memberName,
    required ProfileTimeFilter timeFilter,
    DateTimeRange? customRange,
    bool isMansurOfficeSection = false,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final expenses = allTransactions.where((t) {
      final isExp = t.type == TransactionType.expense || t.type == TransactionType.creditCardPurchase;
      if (!isExp) return false;

      final isMansur = memberName.toLowerCase().contains('mansur');
      if (isMansur) {
        if (isMansurOfficeSection) {
          // Office staying/food expenses: tagged as Office or office meal/personal
          return t.isOffice;
        } else {
          // Mansur's own personal/home expenses: non-office expenses for Mansur
          final isForMansur = t.forWhom != null && t.forWhom!.toLowerCase().contains('mansur');
          return isForMansur && !t.isOffice;
        }
      } else {
        // Other members (Samia, Sarmin, Saria, Mayaz, Manjarul, etc.)
        return VoiceSplitParser.matchesMember(t.forWhom, memberName);
      }
    }).toList();

    return expenses.where((t) {
      final txDate = DateTime(t.date.year, t.date.month, t.date.day);
      switch (timeFilter) {
        case ProfileTimeFilter.daily:
          return txDate.isAtSameMomentAs(today);
        case ProfileTimeFilter.weekly:
          final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
          return !txDate.isBefore(startOfWeek) && !txDate.isAfter(today);
        case ProfileTimeFilter.monthly:
          return t.date.year == now.year && t.date.month == now.month;
        case ProfileTimeFilter.yearly:
          return t.date.year == now.year;
        case ProfileTimeFilter.custom:
          if (customRange == null) return true;
          final start = DateTime(customRange.start.year, customRange.start.month, customRange.start.day);
          final end = DateTime(customRange.end.year, customRange.end.month, customRange.end.day, 23, 59, 59);
          return !t.date.isBefore(start) && !t.date.isAfter(end);
      }
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
  }
}

