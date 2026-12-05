import '../models/payment_models.dart';
import '../services/api_client.dart';

/// Repository for viewing monthly unpaid alerts and recording full/partial payments.
abstract interface class PaymentsRepository {
  Future<PaymentsMonth> fetchMonth(String month);

  Future<void> savePayment({
    required String studentId,
    required String month,
    required double amount,
    required double paidAmount,
    required String currency,
    String? note,
  });
}

class ApiPaymentsRepository implements PaymentsRepository {
  ApiPaymentsRepository({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<PaymentsMonth> fetchMonth(String month) async {
    final json = await _apiClient.getJsonMap(
      '/api/payments',
      query: <String, String>{'month': month},
    );
    return PaymentsMonth.fromJson(json);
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
    final state = resolvePaymentState(amount, paidAmount);
    await _apiClient.postJson(
      '/api/payments',
      body: <String, dynamic>{
        'studentId': studentId,
        'month': month,
        'amount': state.amount,
        'paidAmount': state.paidAmount,
        'currency': currency,
        'status': state.status,
        'note': (note == null || note.trim().isEmpty) ? null : note.trim(),
      },
    );
  }
}
