import 'package:class_manager_admin/data/models/admin_user.dart';
import 'package:class_manager_admin/data/models/approval_models.dart';
import 'package:class_manager_admin/data/models/payment_models.dart';
import 'package:class_manager_admin/data/models/student_models.dart';
import 'package:class_manager_admin/data/repositories/approvals_repository.dart';
import 'package:class_manager_admin/data/repositories/auth_repository.dart';
import 'package:class_manager_admin/data/repositories/payments_repository.dart';
import 'package:class_manager_admin/data/repositories/students_repository.dart';
import 'package:class_manager_admin/main.dart';
import 'package:class_manager_admin/ui/auth/auth_view_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository implements AuthRepository {
  String _baseUrl = 'https://dashboard.sanghakh122333.workers.dev';
  AdminUser? _currentUser;

  @override
  Future<String> loadBaseUrl() async => _baseUrl;

  @override
  Future<void> saveBaseUrl(String baseUrl) async {
    _baseUrl = baseUrl;
  }

  @override
  Future<AdminUser?> restoreSession() async => _currentUser;

  @override
  Future<AdminUser> signInWithCode(String code) async {
    _currentUser = const AdminUser(
      id: 'admin-1',
      name: 'Teacher Sros',
      username: 'srossongha',
      role: 'admin',
      status: 'approved',
    );
    return _currentUser!;
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
  }
}

class _FakeApprovalsRepository implements ApprovalsRepository {
  final List<AppUserItem> _users = <AppUserItem>[
    const AppUserItem(
      id: 'u-pending-1',
      telegramId: 5506220846,
      name: 'Chai',
      username: 'Chai',
      role: 'student',
      status: 'pending',
      createdAt: '2026-12-03T10:00:00Z',
    ),
  ];

  final List<StudentLinkOption> _students = <StudentLinkOption>[];
  String? lastApprovedStudentName;
  String? lastApprovedContact;

  @override
  Future<ApprovalsBundle> fetchApprovals() async {
    return ApprovalsBundle(
      currentUserId: 'admin-1',
      users: List<AppUserItem>.from(_users),
      students: List<StudentLinkOption>.from(_students),
    );
  }

  @override
  Future<void> approveWithNewStudent({
    required String userId,
    required String fullName,
    String? contact,
  }) async {
    lastApprovedStudentName = fullName;
    lastApprovedContact = contact;
    _users.removeWhere((u) => u.id == userId);
    _students.add(
      StudentLinkOption(
        id: 'st-created-1',
        fullName: fullName,
        active: true,
        appUserId: userId,
      ),
    );
  }

  @override
  Future<void> approveWithExistingStudent({
    required String userId,
    String? studentId,
  }) async {
    _users.removeWhere((u) => u.id == userId);
  }

  @override
  Future<void> approveAsAdmin(String userId) async {
    _users.removeWhere((u) => u.id == userId);
  }

  @override
  Future<void> rejectUser(String userId) async {
    _users.removeWhere((u) => u.id == userId);
  }
}

class _FakeStudentsRepository implements StudentsRepository {
  final List<StudentItem> _students = <StudentItem>[
    const StudentItem(
      id: 's1',
      fullName: 'Alice Nguyen',
      contact: '012 345 678',
      active: true,
      createdAt: '2026-12-01T00:00:00Z',
    ),
    const StudentItem(
      id: 's2',
      fullName: 'Bora Kem',
      contact: '099 111 222',
      active: false,
      createdAt: '2026-12-01T00:00:00Z',
    ),
  ];

  @override
  Future<List<StudentItem>> fetchStudents() async =>
      List<StudentItem>.from(_students);

  @override
  Future<StudentDetail> fetchStudentDetail(String studentId) async {
    final student = _students.firstWhere((s) => s.id == studentId);
    return StudentDetail(
      student: student,
      payments: const <StudentPaymentRecord>[],
    );
  }

  @override
  Future<void> createStudent({
    required String fullName,
    String? contact,
  }) async {
    _students.add(
      StudentItem(
        id: 's-${_students.length + 1}',
        fullName: fullName,
        contact: contact,
        active: true,
        createdAt: '2026-12-03T00:00:00Z',
      ),
    );
  }

  @override
  Future<void> updateStudent({
    required String studentId,
    String? fullName,
    String? contact,
    bool? active,
  }) async {}
}

class _FakePaymentsRepository implements PaymentsRepository {
  final List<PaymentItem> _items = <PaymentItem>[
    const PaymentItem(
      studentId: 's1',
      fullName: 'Alice Nguyen',
      contact: '012 345 678',
      amount: 80,
      paidAmount: 0,
      remaining: 80,
      currency: 'USD',
      status: 'unpaid',
      note: '',
    ),
  ];

  @override
  Future<PaymentsMonth> fetchMonth(String month) async {
    final alerts = _items.where((i) => i.needsAlert).toList();
    final remaining = alerts.fold<double>(0, (sum, i) => sum + i.remaining);
    final paid = _items.fold<double>(0, (sum, i) => sum + i.paidAmount);
    final expected = _items.fold<double>(0, (sum, i) => sum + i.amount);

    return PaymentsMonth(
      month: month,
      period: '$month-01',
      monthlyTotalExpected: expected,
      monthlyTotalPaid: paid,
      monthlyTotalRemaining: remaining,
      paidCount: _items.where((i) => i.status == 'paid').length,
      partialCount: _items.where((i) => i.status == 'partial').length,
      unpaidCount: _items.where((i) => i.status == 'unpaid').length,
      items: List<PaymentItem>.from(_items),
    );
  }

  @override
  Future<void> savePayment({
    required String studentId,
    required String month,
    required double amount,
    required double paidAmount,
    required String currency,
    String? note,
  }) async {
    final idx = _items.indexWhere((i) => i.studentId == studentId);
    if (idx == -1) {
      return;
    }
    final old = _items[idx];
    final next = resolvePaymentState(amount, paidAmount);
    _items[idx] = PaymentItem(
      paymentId: 'pay-$studentId',
      studentId: studentId,
      fullName: old.fullName,
      contact: old.contact,
      amount: next.amount,
      paidAmount: next.paidAmount,
      remaining: next.remaining,
      currency: currency,
      status: next.status,
      note: note ?? '',
    );
  }
}

void main() {
  testWidgets(
    'Login -> Approvals (Fill Student Info & Approve) -> Students Search -> Unpaid Alerts Pay Full',
    (WidgetTester tester) async {
      final authRepo = _FakeAuthRepository();
      final approvalsRepo = _FakeApprovalsRepository();
      final studentsRepo = _FakeStudentsRepository();
      final paymentsRepo = _FakePaymentsRepository();

      final authVm = AuthViewModel(authRepository: authRepo);
      await authVm.initialize();

      await tester.pumpWidget(
        ClassAdminApp(
          authViewModel: authVm,
          approvalsRepository: approvalsRepo,
          studentsRepository: studentsRepo,
          paymentsRepository: paymentsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // 1. Starts on LoginScreen
      expect(find.text('Class Admin'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'ABCD-2345');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // 2. Arrives on Approvals tab with pending user "Chai"
      expect(find.text('Pending Requests (1)'), findsOneWidget);
      expect(find.text('Chai'), findsOneWidget);

      await tester.tap(find.text('Fill Info & Approve'));
      await tester.pumpAndSettle();

      // Bottom sheet pre-filled with "Chai"; update name + contact and submit
      final sheetFields = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(sheetFields.at(0), 'Chai Sokha');
      await tester.enterText(sheetFields.at(1), '012 999 888');
      await tester.tap(find.text('Create & Approve Student'));
      await tester.pumpAndSettle();

      expect(approvalsRepo.lastApprovedStudentName, 'Chai Sokha');
      expect(approvalsRepo.lastApprovedContact, '012 999 888');
      expect(find.text('No pending approvals'), findsOneWidget);

      // 3. Switch to Students tab and search
      await tester.tap(find.text('Students'));
      await tester.pumpAndSettle();
      expect(find.text('Alice Nguyen'), findsOneWidget);
      expect(find.text('Bora Kem'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'Alice');
      await tester.pumpAndSettle();
      expect(find.text('Alice Nguyen'), findsOneWidget);
      expect(find.text('Bora Kem'), findsNothing);

      // 4. Switch to Alerts tab and settle payment in 1 tap
      await tester.tap(find.text('Alerts'));
      await tester.pumpAndSettle();
      expect(find.text('\$80'), findsWidgets);
      expect(find.text('Alice Nguyen'), findsOneWidget);

      await tester.tap(find.text('Pay Full'));
      await tester.pumpAndSettle();
      expect(find.text('Everyone paid in full!'), findsOneWidget);
    },
  );
}
