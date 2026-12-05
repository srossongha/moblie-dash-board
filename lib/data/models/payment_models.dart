/// Payment status resolution matching `shared/schemas/payments.ts`.
({double amount, double paidAmount, double remaining, String status})
resolvePaymentState(double fee, double paidSoFar) {
  final safeFee = fee.isFinite && fee > 0 ? fee : 0.0;
  final safePaid = paidSoFar.isFinite && paidSoFar > 0 ? paidSoFar : 0.0;
  final clampedPaid = safeFee > 0 && safePaid > safeFee ? safeFee : safePaid;
  final remaining = double.parse(
    (safeFee - clampedPaid).clamp(0, safeFee).toStringAsFixed(2),
  );
  final status = clampedPaid >= safeFee && safeFee > 0
      ? 'paid'
      : clampedPaid > 0
      ? 'partial'
      : 'unpaid';

  return (
    amount: safeFee,
    paidAmount: clampedPaid,
    remaining: remaining,
    status: status,
  );
}

/// Per-student monthly payment status item from `GET /api/payments`.
class PaymentItem {
  const PaymentItem({
    required this.studentId,
    required this.fullName,
    required this.amount,
    required this.paidAmount,
    required this.remaining,
    required this.currency,
    required this.status,
    required this.note,
    this.paymentId,
    this.contact,
    this.paidAt,
  });

  final String? paymentId;
  final String studentId;
  final String fullName;
  final String? contact;
  final double amount;
  final double paidAmount;
  final double remaining;
  final String currency;
  final String status;
  final String? paidAt;
  final String note;

  bool get needsAlert => status == 'unpaid' || status == 'partial';

  factory PaymentItem.fromJson(Map<String, dynamic> json) {
    return PaymentItem(
      paymentId: json['paymentId'] as String?,
      studentId: json['studentId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      contact: json['contact'] as String?,
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paidAmount'] as num?)?.toDouble() ?? 0,
      remaining: (json['remaining'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'USD',
      status: json['status'] as String? ?? 'unpaid',
      paidAt: json['paidAt'] as String?,
      note: json['note'] as String? ?? '',
    );
  }
}

/// Monthly payment collection summary returned by `GET /api/payments?month=YYYY-MM`.
class PaymentsMonth {
  const PaymentsMonth({
    required this.month,
    required this.period,
    required this.monthlyTotalExpected,
    required this.monthlyTotalPaid,
    required this.monthlyTotalRemaining,
    required this.paidCount,
    required this.partialCount,
    required this.unpaidCount,
    required this.items,
  });

  final String month;
  final String period;
  final double monthlyTotalExpected;
  final double monthlyTotalPaid;
  final double monthlyTotalRemaining;
  final int paidCount;
  final int partialCount;
  final int unpaidCount;
  final List<PaymentItem> items;

  List<PaymentItem> get alertItems {
    final alerts = items.where((item) => item.needsAlert).toList();
    alerts.sort((a, b) {
      if (a.status != b.status) {
        return a.status == 'unpaid' ? -1 : 1;
      }
      return b.remaining.compareTo(a.remaining);
    });
    return alerts;
  }

  factory PaymentsMonth.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? const <dynamic>[];
    return PaymentsMonth(
      month: json['month'] as String? ?? '',
      period: json['period'] as String? ?? '',
      monthlyTotalExpected:
          (json['monthlyTotalExpected'] as num?)?.toDouble() ?? 0,
      monthlyTotalPaid: (json['monthlyTotalPaid'] as num?)?.toDouble() ?? 0,
      monthlyTotalRemaining:
          (json['monthlyTotalRemaining'] as num?)?.toDouble() ?? 0,
      paidCount: (json['paidCount'] as num?)?.toInt() ?? 0,
      partialCount: (json['partialCount'] as num?)?.toInt() ?? 0,
      unpaidCount: (json['unpaidCount'] as num?)?.toInt() ?? 0,
      items: rawItems
          .cast<Map<String, dynamic>>()
          .map(PaymentItem.fromJson)
          .toList(),
    );
  }
}
