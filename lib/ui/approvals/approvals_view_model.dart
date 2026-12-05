import 'package:flutter/foundation.dart';

import '../../data/models/approval_models.dart';
import '../../data/repositories/approvals_repository.dart';

/// State container for pending Telegram approvals and inline student creation/linking.
class ApprovalsViewModel extends ChangeNotifier {
  ApprovalsViewModel({required this._repository});

  final ApprovalsRepository _repository;

  ApprovalsBundle? _bundle;
  bool _isLoading = false;
  String? _busyUserId;
  String? _errorMessage;

  ApprovalsBundle? get bundle => _bundle;
  bool get isLoading => _isLoading;
  String? get busyUserId => _busyUserId;
  String? get errorMessage => _errorMessage;

  List<AppUserItem> get pendingUsers =>
      (_bundle?.users ?? const <AppUserItem>[])
          .where((u) => u.status == 'pending')
          .toList();

  List<AppUserItem> get processedUsers =>
      (_bundle?.users ?? const <AppUserItem>[])
          .where((u) => u.status != 'pending')
          .toList();

  List<StudentLinkOption> get students =>
      _bundle?.students ?? const <StudentLinkOption>[];

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _bundle = await _repository.fetchApprovals();
    } catch (err) {
      _errorMessage = err.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> approveWithNewStudent({
    required String userId,
    required String fullName,
    String? contact,
  }) async {
    return _runUserAction(
      userId,
      () => _repository.approveWithNewStudent(
        userId: userId,
        fullName: fullName,
        contact: contact,
      ),
    );
  }

  Future<bool> approveWithExistingStudent({
    required String userId,
    String? studentId,
  }) async {
    return _runUserAction(
      userId,
      () => _repository.approveWithExistingStudent(
        userId: userId,
        studentId: studentId,
      ),
    );
  }

  Future<bool> approveAsAdmin(String userId) async {
    return _runUserAction(userId, () => _repository.approveAsAdmin(userId));
  }

  Future<bool> rejectUser(String userId) async {
    return _runUserAction(userId, () => _repository.rejectUser(userId));
  }

  Future<bool> _runUserAction(
    String userId,
    Future<void> Function() action,
  ) async {
    _busyUserId = userId;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      _bundle = await _repository.fetchApprovals();
      return true;
    } catch (err) {
      _errorMessage = err.toString();
      return false;
    } finally {
      _busyUserId = null;
      notifyListeners();
    }
  }
}
