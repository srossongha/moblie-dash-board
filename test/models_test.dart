import 'package:class_manager_admin/data/models/admin_user.dart';
import 'package:class_manager_admin/data/models/approval_models.dart';
import 'package:class_manager_admin/data/models/payment_models.dart';
import 'package:class_manager_admin/data/models/student_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses AdminUser and MobileLoginResult cleanly', () {
    final result = MobileLoginResult.fromJson(<String, dynamic>{
      'token': 'jwt.token.value',
      'user': <String, dynamic>{
        'id': 'u-1',
        'name': 'Teacher Sros',
        'username': 'srossongha',
        'photoUrl': null,
        'role': 'admin',
        'status': 'approved',
      },
    });

    expect(result.token, 'jwt.token.value');
    expect(result.user.isApprovedAdmin, isTrue);
    expect(result.user.displayName, 'Teacher Sros');
  });

  test('parses ApprovalsBundle and finds linked student', () {
    final bundle = ApprovalsBundle.fromJson(<String, dynamic>{
      'currentUserId': 'admin-1',
      'users': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'u-pending',
          'telegram_id': 5506220846,
          'name': 'Chai',
          'username': 'Chai',
          'role': 'student',
          'status': 'pending',
          'created_at': '2026-12-03T10:00:00Z',
        },
      ],
      'students': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'st-1',
          'full_name': 'Chai Sok',
          'active': true,
          'app_user_id': 'u-pending',
        },
      ],
    });

    expect(bundle.users, hasLength(1));
    expect(bundle.users.first.displayName, 'Chai');
    expect(bundle.linkedStudentFor('u-pending')?.fullName, 'Chai Sok');
  });

  test('parses StudentItem and StudentDetail payment history', () {
    final detail = StudentDetail.fromJson(<String, dynamic>{
      'student': <String, dynamic>{
        'id': 'st-1',
        'full_name': 'Alice Nguyen',
        'contact': '012 888 999',
        'active': true,
        'app_user_id': null,
        'created_at': '2026-12-01T00:00:00Z',
        'linkedUser': null,
      },
      'payments': <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'pay-1',
          'period': '2026-12-01',
          'amount': 80,
          'paid_amount': 30,
          'currency': 'USD',
          'status': 'partial',
          'paid_at': null,
          'note': 'Paid 30 first',
        },
      ],
    });

    expect(detail.student.fullName, 'Alice Nguyen');
    expect(detail.payments.first.monthLabel, '2026-12');
    expect(detail.payments.first.remaining, 50);
  });

  test('resolves payment states and sorts unpaid before partial alerts', () {
    expect(resolvePaymentState(80, 0).status, 'unpaid');
    expect(resolvePaymentState(80, 40).status, 'partial');
    expect(resolvePaymentState(80, 80).status, 'paid');

    final month = PaymentsMonth.fromJson(<String, dynamic>{
      'month': '2026-12',
      'period': '2026-12-01',
      'monthlyTotalExpected': 240,
      'monthlyTotalPaid': 120,
      'monthlyTotalRemaining': 120,
      'paidCount': 1,
      'partialCount': 1,
      'unpaidCount': 1,
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'paymentId': 'p1',
          'studentId': 's1',
          'fullName': 'Paid Student',
          'amount': 80,
          'paidAmount': 80,
          'remaining': 0,
          'currency': 'USD',
          'status': 'paid',
          'note': '',
        },
        <String, dynamic>{
          'paymentId': 'p2',
          'studentId': 's2',
          'fullName': 'Partial Student',
          'amount': 80,
          'paidAmount': 40,
          'remaining': 40,
          'currency': 'USD',
          'status': 'partial',
          'note': '',
        },
        <String, dynamic>{
          'paymentId': null,
          'studentId': 's3',
          'fullName': 'Unpaid Student',
          'amount': 80,
          'paidAmount': 0,
          'remaining': 80,
          'currency': 'USD',
          'status': 'unpaid',
          'note': '',
        },
      ],
    });

    final alerts = month.alertItems;
    expect(alerts.map((e) => e.fullName).toList(), <String>[
      'Unpaid Student',
      'Partial Student',
    ]);
  });
}
