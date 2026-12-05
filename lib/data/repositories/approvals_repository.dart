import '../models/approval_models.dart';
import '../services/api_client.dart';

/// Repository for listing pending Telegram requests and approving/linking/rejecting users.
abstract interface class ApprovalsRepository {
  Future<ApprovalsBundle> fetchApprovals();

  Future<void> approveWithNewStudent({
    required String userId,
    required String fullName,
    String? contact,
  });

  Future<void> approveWithExistingStudent({
    required String userId,
    String? studentId,
  });

  Future<void> approveAsAdmin(String userId);

  Future<void> rejectUser(String userId);
}

class ApiApprovalsRepository implements ApprovalsRepository {
  ApiApprovalsRepository({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<ApprovalsBundle> fetchApprovals() async {
    final json = await _apiClient.getJsonMap('/api/approvals');
    return ApprovalsBundle.fromJson(json);
  }

  @override
  Future<void> approveWithNewStudent({
    required String userId,
    required String fullName,
    String? contact,
  }) async {
    await _apiClient.patchJson(
      '/api/approvals/$userId',
      body: <String, dynamic>{
        'status': 'approved',
        'role': 'student',
        'createStudent': <String, dynamic>{
          'full_name': fullName.trim(),
          'contact': (contact == null || contact.trim().isEmpty)
              ? null
              : contact.trim(),
        },
      },
    );
  }

  @override
  Future<void> approveWithExistingStudent({
    required String userId,
    String? studentId,
  }) async {
    final body = <String, dynamic>{'status': 'approved', 'role': 'student'};
    if (studentId != null) {
      body['studentId'] = studentId;
    }
    await _apiClient.patchJson('/api/approvals/$userId', body: body);
  }

  @override
  Future<void> approveAsAdmin(String userId) async {
    await _apiClient.patchJson(
      '/api/approvals/$userId',
      body: <String, dynamic>{'status': 'approved', 'role': 'admin'},
    );
  }

  @override
  Future<void> rejectUser(String userId) async {
    await _apiClient.patchJson(
      '/api/approvals/$userId',
      body: <String, dynamic>{'status': 'rejected'},
    );
  }
}
