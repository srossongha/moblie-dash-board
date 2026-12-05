import 'package:flutter/foundation.dart';

import '../../data/models/payment_models.dart';
import '../../data/repositories/payments_repository.dart';

/// Manages the Unpaid & Partial Alerts tab and month selection.
class AlertsViewModel extends ChangeNotifier {
  AlertsViewModel({required this._repository, String? initialMonth})
    : _month = initialMonth ?? currentMonthString();

  final PaymentsRepository _repository;

  String _month;
  PaymentsMonth? _data;
  bool _isLoading = false;
  String? _busyStudentId;
  String? _errorMessage;

  String get month => _month;
  PaymentsMonth? get data => _data;
  bool get isLoading => _isLoading;
  String? get busyStudentId => _busyStudentId;
  String? get errorMessage => _errorMessage;

  List<PaymentItem> get alerts => _data?.alertItems ?? const <PaymentItem>[];
  int get alertCount => alerts.length;
  double get totalRemaining => _data?.monthlyTotalRemaining ?? 0;
  double get totalPaid => _data?.monthlyTotalPaid ?? 0;
  double get totalExpected => _data?.monthlyTotalExpected ?? 0;

  static String currentMonthString([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  Future<void> shiftMonth(int deltaMonths) async {
    final parts = _month.split('-');
    final year = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 2026;
    final monthNum = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 1;
    final shifted = DateTime(year, monthNum + deltaMonths, 1);
    _month = currentMonthString(shifted);
    await load();
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _data = await _repository.fetchMonth(_month);
    } catch (err) {
      _errorMessage = err.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> markFullPaid(PaymentItem item) {
    return savePayment(
      studentId: item.studentId,
      amount: item.amount,
      paidAmount: item.amount,
      currency: item.currency,
      note: item.note,
    );
  }

  Future<bool> savePayment({
    required String studentId,
    required double amount,
    required double paidAmount,
    required String currency,
    String? note,
  }) async {
    _busyStudentId = studentId;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.savePayment(
        studentId: studentId,
        month: _month,
        amount: amount,
        paidAmount: paidAmount,
        currency: currency,
        note: note,
      );
      _data = await _repository.fetchMonth(_month);
      return true;
    } catch (err) {
      _errorMessage = err.toString();
      return false;
    } finally {
      _busyStudentId = null;
      notifyListeners();
    }
  }
}
