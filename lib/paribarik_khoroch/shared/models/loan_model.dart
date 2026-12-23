import '../enums/loan_recording_mode.dart';

class LoanModel {
  final String id;
  final String lender; // e.g. BRAC Bank, Hosenabibar Aihan, Big Sister
  final String loanType; // Bank Loan, Personal Debt, etc.
  final double originalAmount;
  final double openingBalance;
  final double paidAmount;
  final double monthlyInstallment;
  final String deductionFrom; // e.g. Pubali Bank
  final int deductionDayOfMonth; // e.g. 5th of each month
  final LoanRecordingMode recordingMode;
  final bool isRecurring;
  final bool isActive;
  final DateTime? startDate;
  final DateTime? dueDate;
  final String? notes;
  final String? tenure;
  final int totalInstallments;
  final int initialPaidInstallments;
  final int trackedPaidInstallments;

  LoanModel({
    required this.id,
    required this.lender,
    this.loanType = 'Bank Loan',
    this.originalAmount = 0.0,
    this.openingBalance = 0.0,
    this.paidAmount = 0.0,
    this.monthlyInstallment = 0.0,
    this.deductionFrom = 'Pubali Bank',
    this.deductionDayOfMonth = 8,
    this.recordingMode = LoanRecordingMode.confirmBeforePost,
    this.isRecurring = false,
    this.isActive = true,
    this.startDate,
    this.dueDate,
    this.notes,
    this.tenure,
    this.totalInstallments = 0,
    this.initialPaidInstallments = 0,
    this.trackedPaidInstallments = 0,
  });

  bool get hasInstallmentSchedule => totalInstallments > 0 && monthlyInstallment > 0;

  int get paidInstallmentsCount =>
      totalInstallments > 0 ? (initialPaidInstallments + trackedPaidInstallments).clamp(0, totalInstallments) : 0;

  int get remainingInstallmentsCount =>
      totalInstallments > 0 ? (totalInstallments - paidInstallmentsCount).clamp(0, totalInstallments) : 0;

  double get totalPayableWithInterest =>
      hasInstallmentSchedule ? (totalInstallments * monthlyInstallment) : originalAmount;

  double get totalInterest =>
      hasInstallmentSchedule ? (totalPayableWithInterest - originalAmount).clamp(0.0, double.infinity) : 0.0;

  double get totalPaidSoFar =>
      hasInstallmentSchedule ? (initialPaidInstallments * monthlyInstallment) + paidAmount : paidAmount;

  DateTime? get nextInstallmentDate => (hasInstallmentSchedule && startDate != null && remainingInstallmentsCount > 0)
      ? DateTime(startDate!.year, startDate!.month + paidInstallmentsCount, startDate!.day)
      : null;

  DateTime? get lastInstallmentDate => (hasInstallmentSchedule && startDate != null)
      ? DateTime(startDate!.year, startDate!.month + totalInstallments - 1, startDate!.day)
      : null;

  double get remainingAmount {
    final base = openingBalance > 0 ? openingBalance : originalAmount;
    final remaining = base - paidAmount;
    return remaining > 0 ? remaining : 0.0;
  }

  LoanModel copyWith({
    String? id,
    String? lender,
    String? loanType,
    double? originalAmount,
    double? openingBalance,
    double? paidAmount,
    double? monthlyInstallment,
    String? deductionFrom,
    int? deductionDayOfMonth,
    LoanRecordingMode? recordingMode,
    bool? isRecurring,
    bool? isActive,
    DateTime? startDate,
    DateTime? dueDate,
    String? notes,
    String? tenure,
    int? totalInstallments,
    int? initialPaidInstallments,
    int? trackedPaidInstallments,
  }) {
    return LoanModel(
      id: id ?? this.id,
      lender: lender ?? this.lender,
      loanType: loanType ?? this.loanType,
      originalAmount: originalAmount ?? this.originalAmount,
      openingBalance: openingBalance ?? this.openingBalance,
      paidAmount: paidAmount ?? this.paidAmount,
      monthlyInstallment: monthlyInstallment ?? this.monthlyInstallment,
      deductionFrom: deductionFrom ?? this.deductionFrom,
      deductionDayOfMonth: deductionDayOfMonth ?? this.deductionDayOfMonth,
      recordingMode: recordingMode ?? this.recordingMode,
      isRecurring: isRecurring ?? this.isRecurring,
      isActive: isActive ?? this.isActive,
      startDate: startDate ?? this.startDate,
      dueDate: dueDate ?? this.dueDate,
      notes: notes ?? this.notes,
      tenure: tenure ?? this.tenure,
      totalInstallments: totalInstallments ?? this.totalInstallments,
      initialPaidInstallments: initialPaidInstallments ?? this.initialPaidInstallments,
      trackedPaidInstallments: trackedPaidInstallments ?? this.trackedPaidInstallments,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'lender': lender,
    'loanType': loanType,
    'originalAmount': originalAmount,
    'openingBalance': openingBalance,
    'paidAmount': paidAmount,
    'monthlyInstallment': monthlyInstallment,
    'deductionFrom': deductionFrom,
    'deductionDayOfMonth': deductionDayOfMonth,
    'recordingMode': recordingMode.name,
    'isRecurring': isRecurring,
    'isActive': isActive,
    'startDate': startDate?.toIso8601String(),
    'dueDate': dueDate?.toIso8601String(),
    'notes': notes,
    'tenure': tenure,
    'totalInstallments': totalInstallments,
    'initialPaidInstallments': initialPaidInstallments,
    'trackedPaidInstallments': trackedPaidInstallments,
  };

  factory LoanModel.fromMap(Map<String, dynamic> map) {
    return LoanModel(
      id: map['id'] ?? '',
      lender: map['lender'] ?? '',
      loanType: map['loanType'] ?? 'Bank Loan',
      originalAmount: (map['originalAmount'] ?? 0.0).toDouble(),
      openingBalance: (map['openingBalance'] ?? 0.0).toDouble(),
      paidAmount: (map['paidAmount'] ?? 0.0).toDouble(),
      monthlyInstallment: (map['monthlyInstallment'] ?? 0.0).toDouble(),
      deductionFrom: map['deductionFrom'] ?? 'Pubali Bank',
      deductionDayOfMonth: (map['deductionDayOfMonth'] ?? 1).toInt(),
      recordingMode: LoanRecordingMode.values.firstWhere(
        (e) => e.name == map['recordingMode'],
        orElse: () => LoanRecordingMode.confirmBeforePost,
      ),
      isRecurring: map['isRecurring'] ?? false,
      isActive: map['isActive'] ?? true,
      startDate: map['startDate'] != null ? DateTime.parse(map['startDate']) : null,
      dueDate: map['dueDate'] != null ? DateTime.parse(map['dueDate']) : null,
      notes: map['notes'],
      tenure: map['tenure'],
      totalInstallments: (map['totalInstallments'] ?? 0).toInt(),
      initialPaidInstallments: (map['initialPaidInstallments'] ?? 0).toInt(),
      trackedPaidInstallments: (map['trackedPaidInstallments'] ?? 0).toInt(),
    );
  }

  static LoanModel get defaultBracBankLoan => LoanModel(
    id: 'brac_loan',
    lender: 'BRAC Bank',
    loanType: 'Bank Loan',
    originalAmount: 1000000.0,
    openingBalance: 316170.0, // 15 remaining installments * 21,078
    monthlyInstallment: 21078.0,
    deductionFrom: 'Pubali Bank',
    deductionDayOfMonth: 8,
    recordingMode: LoanRecordingMode.confirmBeforePost,
    isRecurring: true,
    isActive: true,
    startDate: DateTime(2023, 3, 8),
    tenure: '5 Years',
    totalInstallments: 60,
    initialPaidInstallments: 45,
    notes: 'Monthly salary deduction from Pubali Bank',
  );

  static List<LoanModel> get defaultInitialLoans => [
    defaultBracBankLoan,
    LoanModel(
      id: 'debt_aihan',
      lender: 'Hosenabibar Aihan',
      loanType: 'Personal Debt',
      originalAmount: 42000.0,
      openingBalance: 42000.0,
      isActive: true,
    ),
    LoanModel(
      id: 'debt_big_sister',
      lender: 'Big Sister / Boro Apa',
      loanType: 'Personal Debt',
      originalAmount: 100000.0,
      openingBalance: 100000.0,
      isActive: true,
    ),
  ];
}

