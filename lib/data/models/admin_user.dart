/// Authenticated user profile returned by `/api/auth/me` and `/api/auth/mobile-code/exchange`.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.role,
    required this.status,
    this.name,
    this.username,
    this.photoUrl,
  });

  final String id;
  final String? name;
  final String? username;
  final String? photoUrl;
  final String role;
  final String status;

  bool get isApprovedAdmin => role == 'admin' && status == 'approved';

  String get displayName {
    if (name != null && name!.trim().isNotEmpty) {
      return name!.trim();
    }
    if (username != null && username!.trim().isNotEmpty) {
      return '@${username!.trim()}';
    }
    return 'Admin';
  }

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: json['id'] as String? ?? '',
      name: json['name'] as String?,
      username: json['username'] as String?,
      photoUrl: json['photoUrl'] as String?,
      role: json['role'] as String? ?? '',
      status: json['status'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'username': username,
      'photoUrl': photoUrl,
      'role': role,
      'status': status,
    };
  }
}

/// Response payload from `POST /api/auth/mobile-code/exchange`.
class MobileLoginResult {
  const MobileLoginResult({required this.token, required this.user});

  final String token;
  final AdminUser user;

  factory MobileLoginResult.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    if (rawUser is! Map<String, dynamic>) {
      throw const FormatException('Missing user in mobile login response');
    }
    final token = json['token'] as String? ?? '';
    if (token.isEmpty) {
      throw const FormatException('Missing token in mobile login response');
    }
    return MobileLoginResult(token: token, user: AdminUser.fromJson(rawUser));
  }
}
