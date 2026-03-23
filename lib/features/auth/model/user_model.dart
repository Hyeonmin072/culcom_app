/// 사용자 모델
class UserModel {
  final String id;
  final String email;
  final String name;
  final String? branchId; // 선택한 지점 ID
  final String role; // "admin", "manager", "leader", "member"
  final String level; // "lv.1", "lv.2", "lv.3", "lv.4", "lv.5"
  final String? profileImageUrl; // 프로필 사진 URL
  final String? bio; // 자기 소개

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    this.branchId,
    this.role = 'member', // 기본값: member
    this.level = 'lv.1', // 기본값: lv.1
    this.profileImageUrl,
    this.bio,
  });

  /// JSON으로부터 UserModel 생성
  factory UserModel.fromJson(Map<String, dynamic> json) {
    // 안전하게 타입 변환 및 null 체크
    final id = json['id']?.toString() ?? '';
    final email = json['email']?.toString() ?? '';
    final name = json['name']?.toString() ?? '';
    final branchId = json['branchId']?.toString();
    final role = json['role']?.toString() ?? 'member';
    final level = json['level']?.toString() ?? 'lv.1';
    final profileImageUrl = json['profileImageUrl']?.toString();
    final bio = json['bio']?.toString();
    
    return UserModel(
      id: id,
      email: email,
      name: name,
      branchId: branchId,
      role: role,
      level: level,
      profileImageUrl: profileImageUrl,
      bio: bio,
    );
  }

  /// UserModel을 JSON으로 변환
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'branchId': branchId,
      'role': role,
      'level': level,
      'profileImageUrl': profileImageUrl,
      'bio': bio,
    };
  }

  /// 권한 체크 헬퍼 메서드
  bool get isAdmin => role == 'admin';
  bool get isManager => role == 'manager';
  bool get isLeader => role == 'leader';
  bool get isMember => role == 'member';

  /// copyWith 메서드
  UserModel copyWith({
    String? id,
    String? email,
    String? name,
    String? branchId,
    String? role,
    String? level,
    String? profileImageUrl,
    String? bio,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      branchId: branchId ?? this.branchId,
      role: role ?? this.role,
      level: level ?? this.level,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      bio: bio ?? this.bio,
    );
  }
}

