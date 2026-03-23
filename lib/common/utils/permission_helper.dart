import '../../features/auth/model/user_model.dart';
import '../../features/class/model/class_model.dart';

/// 권한 체크 헬퍼 클래스
/// 게시판 접근, 채팅방 접근 등 다양한 기능의 권한 제어
class PermissionHelper {
  // 싱글톤 패턴
  PermissionHelper._();
  static final PermissionHelper instance = PermissionHelper._();

  /// ==========================================
  /// 게시판 접근 권한 체크
  /// ==========================================

  /// 지점별 게시판 접근 권한 체크
  /// - admin/manager: 모든 지점 게시판 접근 가능
  /// - leader/member: 본인이 소속된 지점 게시판만 접근 가능
  bool canAccessBranchBoard({
    required UserModel? user,
    required String? branchId,
  }) {
    if (user == null) return false;

    // admin, manager는 모든 지점 접근 가능
    if (user.isAdmin || user.isManager) return true;

    // 사용자의 지점 ID와 게시판의 지점 ID가 일치해야 함
    return user.branchId == branchId;
  }

  /// 지점별 게시판 글 작성 권한 체크
  /// - admin/manager만 작성 가능
  bool canWriteBranchBoard(UserModel? user) {
    if (user == null) return false;
    return user.isAdmin || user.isManager;
  }

  /// 클래스별 게시판 접근 권한 체크
  /// - 해당 클래스의 리더 또는 멤버만 접근 가능
  bool canAccessClassBoard({
    required UserModel? user,
    required ClassModel classModel,
  }) {
    if (user == null) return false;

    // admin/manager는 모든 클래스 접근 가능
    if (user.isAdmin || user.isManager) return true;

    // 해당 클래스의 리더 또는 멤버인지 확인
    return classModel.leaderId == user.id ||
           classModel.memberIds.contains(user.id);
  }

  /// 클래스별 게시판 글 작성 권한 체크
  /// - admin/manager/leader/멤버(해당 클래스 소속) 작성 가능
  bool canWriteClassBoard({
    required UserModel? user,
    required ClassModel classModel,
  }) {
    if (user == null) return false;

    // admin/manager는 모든 클래스에 작성 가능
    if (user.isAdmin || user.isManager) return true;

    // 해당 클래스의 리더 또는 멤버인지 확인
    return classModel.leaderId == user.id ||
           classModel.memberIds.contains(user.id);
  }

  /// 레벨별 게시판 접근 권한 체크
  /// - admin/manager: 모든 레벨 접근 가능
  /// - leader: 자신의 레벨만 접근 가능
  /// - member: 레벨별 게시판 접근 불가
  bool canAccessLevelBoard({
    required UserModel? user,
    required String level,
  }) {
    if (user == null) return false;

    // admin/manager는 모든 레벨 접근 가능
    if (user.isAdmin || user.isManager) return true;

    // leader만 자신의 레벨 접근 가능
    if (user.isLeader) {
      return user.level == level;
    }

    // member는 접근 불가
    return false;
  }

  /// 레벨별 게시판 글 작성 권한 체크
  /// - admin/manager: 모든 레벨 작성 가능
  /// - leader: 자신의 레벨만 작성 가능
  bool canWriteLevelBoard({
    required UserModel? user,
    required String level,
  }) {
    if (user == null) return false;

    // admin/manager는 모든 레벨 작성 가능
    if (user.isAdmin || user.isManager) return true;

    // leader만 자신의 레벨 작성 가능
    if (user.isLeader) {
      return user.level == level;
    }

    return false;
  }

  /// ==========================================
  /// 채팅방 접근 권한 체크
  /// ==========================================

  /// 클래스 채팅방 접근 권한 체크
  /// - 해당 클래스의 리더 또는 멤버만 접근 가능
  bool canAccessClassChat({
    required UserModel? user,
    required ClassModel classModel,
  }) {
    if (user == null) return false;

    // admin/manager는 모든 채팅방 접근 가능
    if (user.isAdmin || user.isManager) return true;

    // 해당 클래스의 리더 또는 멤버인지 확인
    return classModel.leaderId == user.id ||
           classModel.memberIds.contains(user.id);
  }

  /// ==========================================
  /// 단어장 관리 권한 체크
  /// ==========================================

  /// 단어 추가/삭제 권한 체크 (리더 전용)
  bool canManageWordbook({
    required UserModel? user,
    required ClassModel classModel,
  }) {
    if (user == null) return false;

    // 해당 클래스의 리더인지 확인
    return classModel.leaderId == user.id;
  }

  /// 단어 퀴즈 접근 권한 체크 (멤버 전용)
  bool canAccessWordQuiz({
    required UserModel? user,
    required ClassModel classModel,
  }) {
    if (user == null) return false;

    // 해당 클래스의 리더 또는 멤버인지 확인
    return classModel.leaderId == user.id ||
           classModel.memberIds.contains(user.id);
  }

  /// ==========================================
  /// 클래스 관리 권한 체크
  /// ==========================================

  /// 클래스 생성 권한 체크
  /// - admin/manager/leader만 클래스 생성 가능
  bool canCreateClass(UserModel? user) {
    if (user == null) return false;
    return user.isAdmin || user.isManager || user.isLeader;
  }

  /// 클래스 수정/삭제 권한 체크
  /// - admin/manager: 모든 클래스 수정/삭제 가능
  /// - leader: 자신이 리더인 클래스만 수정/삭제 가능
  bool canManageClass({
    required UserModel? user,
    required ClassModel classModel,
  }) {
    if (user == null) return false;

    // admin/manager는 모든 클래스 관리 가능
    if (user.isAdmin || user.isManager) return true;

    // leader는 자신이 리더인 클래스만 관리 가능
    return classModel.leaderId == user.id;
  }

  /// ==========================================
  /// 사용자 관리 권한 체크
  /// ==========================================

  /// 사용자 정보 수정 권한 체크
  /// - admin/manager: 모든 사용자 정보 수정 가능
  /// - 일반 사용자: 본인 정보만 수정 가능
  bool canEditUser({
    required UserModel? currentUser,
    required String targetUserId,
  }) {
    if (currentUser == null) return false;

    // admin/manager는 모든 사용자 수정 가능
    if (currentUser.isAdmin || currentUser.isManager) return true;

    // 본인 정보만 수정 가능
    return currentUser.id == targetUserId;
  }

  /// ==========================================
  /// 게시글 수정/삭제 권한 체크
  /// ==========================================

  /// 게시글 수정/삭제 권한 체크
  /// - admin/manager: 모든 게시글 수정/삭제 가능
  /// - 일반 사용자: 본인 게시글만 수정/삭제 가능
  bool canManagePost({
    required UserModel? currentUser,
    required String authorId,
  }) {
    if (currentUser == null) return false;

    // admin/manager는 모든 게시글 관리 가능
    if (currentUser.isAdmin || currentUser.isManager) return true;

    // 본인 게시글만 관리 가능
    return currentUser.id == authorId;
  }

  /// 댓글 삭제 권한 체크
  /// - admin/manager: 모든 댓글 삭제 가능
  /// - 일반 사용자: 본인 댓글만 삭제 가능
  bool canDeleteComment({
    required UserModel? currentUser,
    required String authorId,
  }) {
    if (currentUser == null) return false;

    // admin/manager는 모든 댓글 삭제 가능
    if (currentUser.isAdmin || currentUser.isManager) return true;

    // 본인 댓글만 삭제 가능
    return currentUser.id == authorId;
  }
}
