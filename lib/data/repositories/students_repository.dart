import '../models/student_models.dart';
import '../services/api_client.dart';

/// Repository for checking, adding, and editing student records.
abstract interface class StudentsRepository {
  Future<List<StudentItem>> fetchStudents();
  Future<StudentDetail> fetchStudentDetail(String studentId);
  Future<void> createStudent({required String fullName, String? contact});
  Future<void> updateStudent({
    required String studentId,
    String? fullName,
    String? contact,
    bool? active,
  });
}

class ApiStudentsRepository implements StudentsRepository {
  ApiStudentsRepository({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<List<StudentItem>> fetchStudents() async {
    final list = await _apiClient.getJsonList('/api/students');
    return list.cast<Map<String, dynamic>>().map(StudentItem.fromJson).toList();
  }

  @override
  Future<StudentDetail> fetchStudentDetail(String studentId) async {
    final json = await _apiClient.getJsonMap('/api/students/$studentId');
    return StudentDetail.fromJson(json);
  }

  @override
  Future<void> createStudent({
    required String fullName,
    String? contact,
  }) async {
    await _apiClient.postJson(
      '/api/students',
      body: <String, dynamic>{
        'full_name': fullName.trim(),
        'contact': (contact == null || contact.trim().isEmpty)
            ? null
            : contact.trim(),
      },
    );
  }

  @override
  Future<void> updateStudent({
    required String studentId,
    String? fullName,
    String? contact,
    bool? active,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) {
      body['full_name'] = fullName.trim();
    }
    if (contact != null) {
      body['contact'] = contact.trim().isEmpty ? null : contact.trim();
    }
    if (active != null) {
      body['active'] = active;
    }
    await _apiClient.patchJson('/api/students/$studentId', body: body);
  }
}
