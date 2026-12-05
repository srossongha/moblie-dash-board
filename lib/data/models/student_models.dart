/// Summary of a Telegram account linked to a student.
class LinkedUserSummary {
  const LinkedUserSummary({
    required this.id,
    required this.status,
    this.name,
    this.username,
  });

  final String id;
  final String? name;
  final String? username;
  final String status;

  String get displayLabel {
    if (username != null && username!.trim().isNotEmpty) {
      return '@${username!.trim()}';
    }
    if (name != null && name!.trim().isNotEmpty) {
      return name!.trim();
    }
    return 'Linked';
  }

  factory LinkedUserSummary.fromJson(Map<String, dynamic> json) {
    return LinkedUserSummary(
      id: json['id'] as String? ?? '',
      name: json['name'] as String?,
      username: json['username'] as String?,
      status: json['status'] as String? ?? '',
    );
  }
}

/// Student record returned by `/api/students`.
class StudentItem {
  const StudentItem({
    required this.id,
    required this.fullName,
    required this.active,
    required this.createdAt,
    this.contact,
    this.appUserId,
    this.linkedUser,
  });

  final String id;
  final String fullName;
  final String? contact;
  final bool active;
  final String? appUserId;
  final String createdAt;
  final LinkedUserSummary? linkedUser;

  factory StudentItem.fromJson(Map<String, dynamic> json) {
    final rawLinked = json['linkedUser'];
    return StudentItem(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      contact: json['contact'] as String?,
      active: json['active'] as bool? ?? true,
      appUserId: json['app_user_id'] as String?,
      createdAt: json['created_at'] as String? ?? '',
      linkedUser: rawLinked is Map<String, dynamic>
          ? LinkedUserSummary.fromJson(rawLinked)
          : null,
    );
  }
}

/// A historical monthly payment record returned inside `GET /api/students/:id`.
class StudentPaymentRecord {
  const StudentPaymentRecord({
    required this.id,
    required this.period,
    required this.amount,
    required this.paidAmount,
    required this.currency,
    required this.status,
    this.paidAt,
    this.note,
  });

  final String id;
  final String period;
  final double amount;
  final double paidAmount;
  final String currency;
  final String status;
  final String? paidAt;
  final String? note;

  String get monthLabel => period.length >= 7 ? period.substring(0, 7) : period;

  double get remaining =>
      ((amount - paidAmount) < 0 ? 0.0 : (amount - paidAmount));

  factory StudentPaymentRecord.fromJson(Map<String, dynamic> json) {
    return StudentPaymentRecord(
      id: json['id'] as String? ?? '',
      period: json['period'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'USD',
      status: json['status'] as String? ?? 'unpaid',
      paidAt: json['paid_at'] as String?,
      note: json['note'] as String?,
    );
  }
}

/// Detail response from `GET /api/students/:id`.
class StudentDetail {
  const StudentDetail({required this.student, required this.payments});

  final StudentItem student;
  final List<StudentPaymentRecord> payments;

  factory StudentDetail.fromJson(Map<String, dynamic> json) {
    final rawStudent = json['student'];
    if (rawStudent is! Map<String, dynamic>) {
      throw const FormatException('Missing student object');
    }
    final rawPayments = json['payments'] as List<dynamic>? ?? const <dynamic>[];

    return StudentDetail(
      student: StudentItem.fromJson(rawStudent),
      payments: rawPayments
          .cast<Map<String, dynamic>>()
          .map(StudentPaymentRecord.fromJson)
          .toList(),
    );
  }
}
