import 'package:flutter/foundation.dart';

import '../../data/models/student_models.dart';
import '../../data/repositories/students_repository.dart';

enum StudentStatusFilter { all, active, inactive }

/// Manages student roster search, filters, creation, edits, and detail lookup.
class StudentsViewModel extends ChangeNotifier {
  StudentsViewModel({required this._repository});

  final StudentsRepository _repository;

  List<StudentItem> _students = const <StudentItem>[];
  String _search = '';
  StudentStatusFilter _filter = StudentStatusFilter.all;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  List<StudentItem> get allStudents => _students;
  String get search => _search;
  StudentStatusFilter get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  List<StudentItem> get filteredStudents {
    final query = _search.trim().toLowerCase();
    return _students.where((student) {
      if (_filter == StudentStatusFilter.active && !student.active) {
        return false;
      }
      if (_filter == StudentStatusFilter.inactive && student.active) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      final nameMatch = student.fullName.toLowerCase().contains(query);
      final contactMatch = (student.contact ?? '').toLowerCase().contains(
        query,
      );
      final tgMatch = (student.linkedUser?.username ?? '')
          .toLowerCase()
          .contains(query);
      return nameMatch || contactMatch || tgMatch;
    }).toList();
  }

  void setSearch(String value) {
    _search = value;
    notifyListeners();
  }

  void setFilter(StudentStatusFilter value) {
    _filter = value;
    notifyListeners();
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _students = await _repository.fetchStudents();
    } catch (err) {
      _errorMessage = err.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<StudentDetail> fetchDetail(String studentId) {
    return _repository.fetchStudentDetail(studentId);
  }

  Future<bool> createStudent({
    required String fullName,
    String? contact,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.createStudent(fullName: fullName, contact: contact);
      _students = await _repository.fetchStudents();
      return true;
    } catch (err) {
      _errorMessage = err.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateStudent({
    required String studentId,
    String? fullName,
    String? contact,
    bool? active,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.updateStudent(
        studentId: studentId,
        fullName: fullName,
        contact: contact,
        active: active,
      );
      _students = await _repository.fetchStudents();
      return true;
    } catch (err) {
      _errorMessage = err.toString();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
