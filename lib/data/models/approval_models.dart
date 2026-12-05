/// A Telegram user record returned by `/api/approvals`.
class AppUserItem {
  const AppUserItem({
    required this.id,
    required this.telegramId,
    required this.role,
    required this.status,
    required this.createdAt,
    this.name,
    this.username,
    this.photoUrl,
    this.lastLoginAt,
    this.approvedAt,
  });

  final String id;
  final int telegramId;
  final String? name;
  final String? username;
  final String? photoUrl;
  final String role;
  final String status;
  final String createdAt;
  final String? lastLoginAt;
  final String? approvedAt;

  String get displayName {
    if (name != null && name!.trim().isNotEmpty) {
      return name!.trim();
    }
    if (username != null && username!.trim().isNotEmpty) {
      return '@${username!.trim()}';
    }
    return 'Telegram #$telegramId';
  }

  factory AppUserItem.fromJson(Map<String, dynamic> json) {
    return AppUserItem(
      id: json['id'] as String? ?? '',
      telegramId: (json['telegram_id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String?,
      username: json['username'] as String?,
      photoUrl: json['photo_url'] as String?,
      role: json['role'] as String? ?? 'student',
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] as String? ?? '',
      lastLoginAt: json['last_login_at'] as String?,
      approvedAt: json['approved_at'] as String?,
    );
  }
}

/// Student option used for linking inside `/api/approvals`.
class StudentLinkOption {
  const StudentLinkOption({
    required this.id,
    required this.fullName,
    required this.active,
    this.appUserId,
  });

  final String id;
  final String fullName;
  final bool active;
  final String? appUserId;

  factory StudentLinkOption.fromJson(Map<String, dynamic> json) {
    return StudentLinkOption(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      active: json['active'] as bool? ?? true,
      appUserId: json['app_user_id'] as String?,
    );
  }
}

/// Bundle returned by `GET /api/approvals`.
class ApprovalsBundle {
  const ApprovalsBundle({
    required this.currentUserId,
    required this.users,
    required this.students,
  });

  final String currentUserId;
  final List<AppUserItem> users;
  final List<StudentLinkOption> students;

  StudentLinkOption? linkedStudentFor(String userId) {
    for (final student in students) {
      if (student.appUserId == userId) {
        return student;
      }
    }
    return null;
  }

  factory ApprovalsBundle.fromJson(Map<String, dynamic> json) {
    final rawUsers = json['users'] as List<dynamic>? ?? const <dynamic>[];
    final rawStudents = json['students'] as List<dynamic>? ?? const <dynamic>[];

    return ApprovalsBundle(
      currentUserId: json['currentUserId'] as String? ?? '',
      users: rawUsers
          .cast<Map<String, dynamic>>()
          .map(AppUserItem.fromJson)
          .toList(),
      students: rawStudents
          .cast<Map<String, dynamic>>()
          .map(StudentLinkOption.fromJson)
          .toList(),
    );
  }
}
