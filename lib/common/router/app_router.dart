import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/screen/login_screen.dart';
import '../../features/auth/screen/signup_screen.dart';
import '../../features/home/screen/home_screen.dart';
import '../../features/board/screen/board_screen.dart';
import '../../features/board/screen/post_create_screen.dart';
import '../../features/board/screen/post_detail_screen.dart';
import '../../features/board/screen/post_edit_screen.dart';
import '../../features/class/screen/wordbook_screen.dart';
import '../../features/class/screen/word_quiz_screen.dart';
import '../../features/class/screen/class_list_screen.dart';
import '../../features/class/screen/class_manage_screen.dart';
import '../../features/class/screen/class_detail_screen.dart';
import '../../features/class/screen/attendance_check_screen.dart';
import '../../features/class/screen/attendance_status_screen.dart';
import '../../features/mypage/screen/my_screen.dart';
import '../../features/mypage/screen/profile_edit_screen.dart';
import '../../features/admin/screen/admin_screen.dart';
import '../../features/manager/screen/manager_screen.dart';
import '../../features/branch/screen/branch_select_screen.dart';
import '../../features/chat/screen/chat_room_list_screen.dart';
import '../../features/chat/screen/chat_detail_screen.dart';
import '../../features/auth/provider/auth_state_provider.dart';

/// 앱 라우터 설정 (GoRouter)
class AppRouter {
  // 인증 관련 경로
  static const String loginPath = '/login';
  static const String signUpPath = '/signup';
  // 하단 탭 인덱스별 경로
  static const String homePath = '/home';
  static const String boardPath = '/board';
  static const String wordbookPath = '/wordbook';
  static const String wordQuizPath = '/word-quiz';
  static const String chatPath = '/chat';
  static const String classListPath = '/class-list';
  static const String classManagePath = '/class-manage';
  static const String classDetailPath = '/class-detail';
  static const String attendanceCheckPath = '/attendance-check';
  static const String attendanceStatusPath = '/attendance-status';
  static const String myPath = '/my';
  static const String profileEditPath = '/profile-edit';
  static const String adminPath = '/admin';
  static const String managerPath = '/manager';
  static const String branchSelectPath = '/branch-select';
  static const String postCreatePath = '/post-create';
  static const String postDetailPath = '/post-detail';
  static const String postEditPath = '/post-edit';
  static const String chatListPath = '/chat-list';
  static const String chatDetailPath = '/chat-detail';

  /// GoRouter 인스턴스 생성
  static GoRouter get router => _router;

  static final GoRouter _router = GoRouter(
    initialLocation: loginPath, // 초기 화면을 로그인으로 설정
    routes: [
      // 로그인 화면
      GoRoute(
        path: loginPath,
        builder: (context, state) => const LoginScreen(),
      ),
      // 회원가입 화면
      GoRoute(
        path: signUpPath,
        builder: (context, state) => const SignUpScreen(),
      ),
      // StatefulShellRoute를 사용하여 하단 탭이 유지되도록 구성
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          // 홈 탭 (index 0)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: homePath,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          // 게시판 탭 (index 1)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: boardPath,
                builder: (context, state) => const BoardScreen(),
              ),
            ],
          ),
          // 채팅 탭 (index 2)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: chatPath,
                builder: (context, state) => const ChatRoomListScreen(),
              ),
            ],
          ),
          // 단어장 탭 (index 3) - 리더용
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: wordbookPath,
                builder: (context, state) => const WordbookScreen(),
              ),
            ],
          ),
          // 퀴즈 탭 (index 3/4) - 멤버/리더용
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: wordQuizPath,
                builder: (context, state) => const WordQuizScreen(),
              ),
            ],
          ),
          // 관리 탭 (index 3) - 매니저용
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: managerPath,
                builder: (context, state) => const ManagerScreen(),
              ),
            ],
          ),
        ],
      ),
      // 마이페이지 화면 (하단 탭에서 제거, 상단바에서 접근)
      GoRoute(
        path: myPath,
        builder: (context, state) => const MyScreen(),
      ),
      // 프로필 수정 화면
      GoRoute(
        path: profileEditPath,
        builder: (context, state) => const ProfileEditScreen(),
      ),
      // 관리자 화면
      GoRoute(
        path: adminPath,
        builder: (context, state) => const AdminScreen(),
      ),
      // 지점 선택 화면
      GoRoute(
        path: branchSelectPath,
        builder: (context, state) => const BranchSelectScreen(),
      ),
      // 클래스 상세 화면
      GoRoute(
        path: classDetailPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final classId = extra?['classId'] as String? ?? 
                       state.uri.queryParameters['classId'] ?? '';
          if (classId.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('클래스 ID가 필요합니다')),
            );
          }
          return ClassDetailScreen(classId: classId);
        },
      ),
      // 출석 체크 화면
      GoRoute(
        path: attendanceCheckPath,
        builder: (context, state) => const AttendanceCheckScreen(),
      ),
      // 출석 현황 화면 (매니저용)
      GoRoute(
        path: attendanceStatusPath,
        builder: (context, state) => const AttendanceStatusScreen(),
      ),
      // 클래스 목록 화면
      GoRoute(
        path: classListPath,
        builder: (context, state) => const ClassListScreen(),
      ),
      // 클래스 관리 화면 (매니저용)
      GoRoute(
        path: classManagePath,
        builder: (context, state) => const ClassManageScreen(),
      ),
      // 게시글 작성 화면
      GoRoute(
        path: postCreatePath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return PostCreateScreen(
            type: extra?['type'] as String? ?? 'branch',
            branchId: extra?['branchId'] as String?,
            classId: extra?['classId'] as String?,
            level: extra?['level'] as String?,
          );
        },
      ),
      // 게시글 상세 화면
      GoRoute(
        path: postDetailPath,
        builder: (context, state) {
          // extra에서 postId 가져오기
          final extra = state.extra as Map<String, dynamic>?;
          final postId = extra?['postId'] as String? ?? 
                       state.uri.queryParameters['postId'] ?? '';
          if (postId.isEmpty) {
            // postId가 없으면 이전 화면으로 돌아가기
            return const Scaffold(
              body: Center(child: Text('게시글 ID가 필요합니다')),
            );
          }
          return PostDetailScreen(postId: postId);
        },
      ),
      // 게시글 수정 화면
      GoRoute(
        path: postEditPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final postId = extra?['postId'] as String? ?? 
                       state.uri.queryParameters['postId'] ?? '';
          if (postId.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('게시글 ID가 필요합니다')),
            );
          }
          return PostEditScreen(postId: postId);
        },
      ),
      // 채팅방 목록 화면
      GoRoute(
        path: chatListPath,
        builder: (context, state) => const ChatRoomListScreen(),
      ),
      // 채팅방 상세 화면
      GoRoute(
        path: chatDetailPath,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final roomId = extra?['roomId'] as String? ?? '';
          final roomName = extra?['roomName'] as String? ?? '채팅방';
          if (roomId.isEmpty) {
            return const Scaffold(
              body: Center(child: Text('채팅방 ID가 필요합니다')),
            );
          }
          return ChatDetailScreen(roomId: roomId, roomName: roomName);
        },
      ),
    ],
  );
}

/// 하단 네비게이션 바가 포함된 Scaffold
class ScaffoldWithNavBar extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const ScaffoldWithNavBar({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserAsync = ref.watch(currentUserProvider);
    
    // 사용자 정보를 기다리는 동안 로딩 표시
    return currentUserAsync.when(
      data: (currentUser) {
        final isLeader = currentUser?.isLeader ?? false;
        final isManager = currentUser?.isManager ?? false;
        final isAdmin = currentUser?.isAdmin ?? false;
        
        // 권한에 따라 다른 탭 구성
        final items = isManager || isAdmin
            ? _buildManagerNavItems()
            : isLeader
                ? _buildLeaderNavItems()
                : _buildMemberNavItems();
        
        // 현재 경로에 따라 올바른 네비게이션 인덱스 계산
        final currentPath = GoRouterState.of(context).uri.path;
        final currentNavIndex = _getNavIndexForPath(currentPath, isLeader, isManager || isAdmin);
        
        // currentIndex를 items.length에 맞게 제한하고, 현재 경로에 맞는 인덱스 사용
        final safeCurrentIndex = currentNavIndex != null && currentNavIndex < items.length
            ? currentNavIndex
            : (navigationShell.currentIndex < items.length
                ? navigationShell.currentIndex
                : 0);
        
        return Scaffold(
          body: navigationShell,
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: safeCurrentIndex,
            onTap: (index) {
              // 매니저는 index 0, 1, 2, 3만 사용 가능 (홈, 게시판, 채팅, 관리)
              if ((isManager || isAdmin) && index > 3) {
                return; // 매니저가 다른 탭 클릭 시 무시
              }
              
              final targetPath = _getPathForIndex(index, isLeader, isManager || isAdmin);
              if (targetPath != null) {
                // 실제 StatefulShellRoute의 branch index로 매핑
                final branchIndex = _getBranchIndexForNavIndex(index, isLeader, isManager || isAdmin);
                
                // 경로가 다를 경우에만 이동
                final currentPath = GoRouterState.of(context).uri.path;
                if (currentPath != targetPath) {
                  // context.go를 먼저 호출하여 경로 변경
                  context.go(targetPath);
                  // 그 다음 branch로 이동 (StatefulShellRoute 유지)
                  if (branchIndex != null) {
                    navigationShell.goBranch(
                      branchIndex,
                      initialLocation: false,
                    );
                  }
                }
              }
            },
            type: BottomNavigationBarType.fixed,
            items: items,
          ),
        );
      },
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        body: Center(child: Text('오류: $error')),
      ),
    );
  }

  List<BottomNavigationBarItem> _buildMemberNavItems() {
    return const [
      BottomNavigationBarItem(
        icon: Icon(Icons.home),
        label: '홈',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.forum),
        label: '게시판',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.chat),
        label: '채팅',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.quiz),
        label: '퀴즈',
      ),
    ];
  }

  List<BottomNavigationBarItem> _buildManagerNavItems() {
    return const [
      BottomNavigationBarItem(
        icon: Icon(Icons.home),
        label: '홈',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.forum),
        label: '게시판',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.chat),
        label: '채팅',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.admin_panel_settings),
        label: '관리',
      ),
    ];
  }

  List<BottomNavigationBarItem> _buildLeaderNavItems() {
    return const [
      BottomNavigationBarItem(
        icon: Icon(Icons.home),
        label: '홈',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.forum),
        label: '게시판',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.chat),
        label: '채팅',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.settings),
        label: '단어장',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.quiz),
        label: '퀴즈',
      ),
    ];
  }

  String? _getPathForIndex(int index, bool isLeader, bool isManager) {
    if (isManager) {
      // 매니저: 홈, 게시판, 채팅, 관리
      switch (index) {
        case 0:
          return AppRouter.homePath;
        case 1:
          return AppRouter.boardPath;
        case 2:
          return AppRouter.chatPath;
        case 3:
          return AppRouter.managerPath;
        default:
          return null;
      }
    } else if (isLeader) {
      // 리더: 홈, 게시판, 채팅, 단어장, 퀴즈
      switch (index) {
        case 0:
          return AppRouter.homePath;
        case 1:
          return AppRouter.boardPath;
        case 2:
          return AppRouter.chatPath;
        case 3:
          return AppRouter.wordbookPath;
        case 4:
          return AppRouter.wordQuizPath;
        default:
          return null;
      }
    } else {
      // 멤버: 홈, 게시판, 채팅, 퀴즈
      switch (index) {
        case 0:
          return AppRouter.homePath;
        case 1:
          return AppRouter.boardPath;
        case 2:
          return AppRouter.chatPath;
        case 3:
          return AppRouter.wordQuizPath;
        default:
          return null;
      }
    }
  }

  /// 현재 경로에 따라 네비게이션 바 인덱스 반환
  int? _getNavIndexForPath(String path, bool isLeader, bool isManager) {
    if (isManager) {
      // 매니저: 홈, 게시판, 채팅, 관리
      if (path == AppRouter.homePath) return 0;
      if (path == AppRouter.boardPath) return 1;
      if (path == AppRouter.chatPath) return 2;
      if (path == AppRouter.managerPath) return 3;
    } else if (isLeader) {
      // 리더: 홈, 게시판, 채팅, 단어장, 퀴즈
      if (path == AppRouter.homePath) return 0;
      if (path == AppRouter.boardPath) return 1;
      if (path == AppRouter.chatPath) return 2;
      if (path == AppRouter.wordbookPath) return 3;
      if (path == AppRouter.wordQuizPath) return 4;
    } else {
      // 멤버: 홈, 게시판, 채팅, 퀴즈
      if (path == AppRouter.homePath) return 0;
      if (path == AppRouter.boardPath) return 1;
      if (path == AppRouter.chatPath) return 2;
      if (path == AppRouter.wordQuizPath) return 3;
    }
    return null;
  }

  /// 네비게이션 바 index를 StatefulShellRoute의 branch index로 매핑
  /// StatefulShellRoute branches:
  ///   0: 홈
  ///   1: 게시판
  ///   2: 채팅
  ///   3: 단어장
  ///   4: 퀴즈
  ///   5: 관리
  int? _getBranchIndexForNavIndex(int navIndex, bool isLeader, bool isManager) {
    if (isManager) {
      // 매니저: navIndex 0->0(홈), 1->1(게시판), 2->2(채팅), 3->5(관리)
      switch (navIndex) {
        case 0:
          return 0; // 홈
        case 1:
          return 1; // 게시판
        case 2:
          return 2; // 채팅
        case 3:
          return 5; // 관리
        default:
          return null;
      }
    } else if (isLeader) {
      // 리더: navIndex 0->0(홈), 1->1(게시판), 2->2(채팅), 3->3(단어장), 4->4(퀴즈)
      switch (navIndex) {
        case 0:
          return 0; // 홈
        case 1:
          return 1; // 게시판
        case 2:
          return 2; // 채팅
        case 3:
          return 3; // 단어장
        case 4:
          return 4; // 퀴즈
        default:
          return null;
      }
    } else {
      // 멤버: navIndex 0->0(홈), 1->1(게시판), 2->2(채팅), 3->4(퀴즈)
      switch (navIndex) {
        case 0:
          return 0; // 홈
        case 1:
          return 1; // 게시판
        case 2:
          return 2; // 채팅
        case 3:
          return 4; // 퀴즈
        default:
          return null;
      }
    }
  }

}

