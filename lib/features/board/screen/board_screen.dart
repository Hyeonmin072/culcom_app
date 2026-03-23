import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/repository/user_repository.dart';
import '../../auth/model/user_model.dart';
import '../../class/repository/class_repository.dart';
import '../../class/model/class_model.dart';
import '../repository/post_repository.dart';
import '../repository/comment_repository.dart';
import '../model/post_model.dart';

/// 게시판 화면
class BoardScreen extends ConsumerStatefulWidget {
  const BoardScreen({super.key});

  @override
  ConsumerState<BoardScreen> createState() => _BoardScreenState();
}

/// 안전하게 레벨 값을 가져오는 헬퍼 함수
String _getSafeLevel(String level) {
  try {
    if (level.isEmpty || level == 'null') {
      return 'lv.1';
    }
    // 유효한 레벨 형식인지 확인
    if (level.startsWith('lv.') && level.length == 4) {
      final levelNum = int.tryParse(level.substring(3));
      if (levelNum != null && levelNum >= 1 && levelNum <= 5) {
        return level;
      }
    }
  } catch (e) {
    // 예외 발생 시 기본값 반환
    return 'lv.1';
  }
  return 'lv.1'; // 기본값
}

class _BoardScreenState extends ConsumerState<BoardScreen> with SingleTickerProviderStateMixin {
  TabController? _tabController;
  
  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);
    
    return currentUserAsync.when(
      data: (currentUser) {
        final isAdmin = currentUser?.isAdmin ?? false;
        final isManager = currentUser?.isManager ?? false;
        final isLeader = currentUser?.isLeader ?? false;
        
        // 레벨 게시판 접근 권한: 매니저, 관리자, 리더 모두 접근 가능
        // 단, 리더는 자신의 레벨만 볼 수 있고, 매니저/관리자는 모든 레벨 볼 수 있음
        final canViewLevelBoard = isAdmin || isManager || isLeader;
        // 매니저는 클래스 탭을 볼 필요 없음 (지점, 레벨만)
        final tabLength = isManager ? 2 : (canViewLevelBoard ? 3 : 2);

        // TabController 초기화 또는 업데이트 (동기적으로 처리)
        if (_tabController == null || _tabController!.length != tabLength) {
          _tabController?.dispose();
          _tabController = TabController(length: tabLength, vsync: this);
        }
        
        // TabController가 null이면 로딩 표시
        if (_tabController == null) {
          return Scaffold(
            appBar: AppBarWithProfile(
              title: '게시판',
              showBackButton: false,
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        
        return _buildBoardContent(
          isAdmin: isAdmin,
          isManager: isManager,
          isLeader: isLeader,
          canViewLevelBoard: canViewLevelBoard,
        );
      },
      loading: () => Scaffold(
        appBar: AppBarWithProfile(
          title: '게시판',
          showBackButton: false,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: const AppBarWithProfile(
          title: '게시판',
          showBackButton: false,
        ),
        body: Center(child: Text('오류: $error')),
      ),
    );
  }
  
  Widget _buildBoardContent({
    required bool isAdmin,
    required bool isManager,
    required bool isLeader,
    required bool canViewLevelBoard,
  }) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '게시판',
        showBackButton: false, // 하단 탭에서 접근하므로 뒤로가기 불필요
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            tabs: isManager
                ? const [
                    Tab(text: '지점'),
                    Tab(text: '레벨'),
                  ]
                : canViewLevelBoard
                    ? const [
                        Tab(text: '지점'),
                        Tab(text: '클래스'),
                        Tab(text: '레벨'),
                      ]
                    : const [
                        Tab(text: '지점'),
                        Tab(text: '클래스'),
                      ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: isManager
            ? [
                // 지점별 게시판
                _buildBranchBoard(),
                // 레벨별 게시판 (매니저 이상 권한)
                _buildLevelBoard(),
              ]
            : canViewLevelBoard
                ? [
                    // 지점별 게시판
                    _buildBranchBoard(),
                    // 클래스별 게시판
                    _buildClassBoard(),
                    // 레벨별 게시판 (매니저 이상 권한)
                    _buildLevelBoard(),
                  ]
                : [
                    // 지점별 게시판
                    _buildBranchBoard(),
                    // 클래스별 게시판
                    _buildClassBoard(),
                  ],
      ),
      floatingActionButton: _buildFloatingActionButton(context, _tabController, isAdmin, isManager, isLeader, currentUser),
    );
  }

  /// FloatingActionButton 빌드 (탭에 따라 다른 동작)
  Widget? _buildFloatingActionButton(
    BuildContext context,
    TabController? tabController,
    bool isAdmin,
    bool isManager,
    bool isLeader,
    UserModel? currentUser,
  ) {
    if (tabController == null) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: tabController,
      builder: (context, child) {
        final currentIndex = tabController.index;
        
        // 지점 게시판 (인덱스 0)
        if (currentIndex == 0) {
          if (!isAdmin && !isManager) return const SizedBox.shrink();
          return FloatingActionButton(
            onPressed: () {
              context.push(
                AppRouter.postCreatePath,
                extra: {
                  'type': 'branch',
                  'branchId': currentUser?.branchId,
                },
              );
            },
            child: const Icon(Icons.add),
          );
        }
        
        // 매니저의 경우: index 1이 레벨 게시판
        if (isManager) {
          if (currentIndex == 1) {
            return FloatingActionButton(
              onPressed: () {
                final level = currentUser?.level ?? 'lv.1';
                context.push(
                  AppRouter.postCreatePath,
                  extra: {
                    'type': 'level',
                    'level': level,
                  },
                );
              },
              child: const Icon(Icons.add),
            );
          }
        } else {
          // 클래스 게시판 (인덱스 1) - 매니저가 아닌 경우만
          if (currentIndex == 1) {
            return StreamBuilder<List<ClassModel>>(
              stream: ClassRepository().getUserClassesStream(currentUser?.id ?? ''),
              builder: (context, snapshot) {
                final classes = snapshot.data ?? [];
                if (classes.isEmpty) return const SizedBox.shrink();
                
                return FloatingActionButton(
                  onPressed: () {
                    if (classes.isNotEmpty) {
                      context.push(
                        AppRouter.postCreatePath,
                        extra: {
                          'type': 'class',
                          'classId': classes.first.id,
                        },
                      );
                    }
                  },
                  child: const Icon(Icons.add),
                );
              },
            );
          }
          
          // 레벨 게시판 (인덱스 2) - 매니저가 아닌 경우만
          if (currentIndex == 2) {
            final canViewAllLevels = isAdmin || isManager;
            
            if (!canViewAllLevels && !isLeader) return const SizedBox.shrink();
            
            return FloatingActionButton(
              onPressed: () {
                final level = currentUser?.level ?? 'lv.1';
                context.push(
                  AppRouter.postCreatePath,
                  extra: {
                    'type': 'level',
                    'level': level,
                  },
                );
              },
              child: const Icon(Icons.add),
            );
          }
        }
        
        return const SizedBox.shrink();
      },
    );
  }

  /// 지점별 게시판
  Widget _buildBranchBoard() {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;
    final branchId = currentUser?.branchId;

    if (branchId == null) {
      return Center(
        child: Text(
          '지점을 선택해주세요',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final postRepository = PostRepository();
    return StreamBuilder<List<PostModel>>(
      stream: postRepository.getPostsStream(
        type: 'branch',
        branchId: branchId,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('오류: ${snapshot.error}'),
          );
        }

        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return Center(
            child: Text(
              '게시글이 없습니다',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index];
            return _BoardScreenState._buildPostCard(context, post);
          },
        );
      },
    );
  }

  /// 클래스별 게시판
  Widget _buildClassBoard() {
    final currentUserAsync = ref.watch(currentUserProvider);
    
    return currentUserAsync.when(
      data: (user) {
        if (user == null) {
          return const Center(child: Text('로그인이 필요합니다'));
        }

        // 사용자가 참여 중인 클래스 목록 가져오기
        return StreamBuilder<List<ClassModel>>(
          stream: ClassRepository().getUserClassesStream(user.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final classes = snapshot.data ?? [];

            return _buildClassPostsList(classes);
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('오류: $error')),
    );
  }

  /// 레벨별 게시판
  Widget _buildLevelBoard() {
    final currentUserAsync = ref.watch(currentUserProvider);
    
    return currentUserAsync.when(
      data: (user) {
        if (user == null) {
          return const Center(child: Text('로그인이 필요합니다'));
        }

        final isAdmin = user.isAdmin;
        final isManager = user.isManager;
        final isLeader = user.isLeader;
        // 매니저/관리자만 모든 레벨 볼 수 있음, 리더는 자신의 레벨만 볼 수 있음
        final canViewAllLevels = isAdmin || isManager;
        
        // 사용자의 레벨 (null 체크 및 안전하게 처리)
        final userLevel = _getSafeLevel(user.level);
        final levels = ['lv.1', 'lv.2', 'lv.3', 'lv.4', 'lv.5'];
        
        // 매니저/관리자는 드롭다운으로 레벨 선택 가능, 리더는 본인 레벨만 표시
        return _LevelBoardContent(
          canViewAllLevels: canViewAllLevels,
          userLevel: userLevel,
          levels: levels,
          isLeader: isLeader,
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('오류: $error')),
    );
  }

  /// 클래스 게시글 목록 표시
  Widget _buildClassPostsList(List<ClassModel> classes) {
    if (classes.isEmpty) {
      return Center(
        child: Text(
          '참여 중인 클래스가 없습니다',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    // 첫 번째 클래스의 게시글 표시 (추후 클래스 선택 기능 추가 가능)
    final classId = classes.first.id;
    final postRepository = PostRepository();
    
    return StreamBuilder<List<PostModel>>(
      stream: postRepository.getPostsStream(
        type: 'class',
        classId: classId,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('오류: ${snapshot.error}'),
          );
        }

        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return Center(
            child: Text(
              '게시글이 없습니다',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index];
            return _BoardScreenState._buildPostCard(context, post);
          },
        );
      },
    );
  }

  /// 레벨 게시글 목록 표시 (정적 메서드로 변경)
  static Widget _buildLevelPostsList(BuildContext context, String level) {
    final postRepository = PostRepository();
    
    return StreamBuilder<List<PostModel>>(
      stream: postRepository.getPostsStream(
        type: 'level',
        level: level,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('오류: ${snapshot.error}'),
          );
        }

        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return Center(
            child: Text(
              '게시글이 없습니다',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: EdgeInsets.zero,
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index];
            return _BoardScreenState._buildPostCard(context, post);
          },
        );
      },
    );
  }

  /// 게시글 카드 위젯 (아카라이브/디시 스타일)
  static Widget _buildPostCard(BuildContext context, PostModel post) {
    final dateFormat = DateFormat('MM/dd HH:mm');
    final userRepository = UserRepository();
    final hasImage = post.imageUrls.isNotEmpty;
    
    return InkWell(
      onTap: () {
        context.push(
          AppRouter.postDetailPath,
          extra: {'postId': post.id},
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
              width: 1,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 작성자 프로필 아이콘
            FutureBuilder(
              future: userRepository.getUser(post.authorId),
              builder: (context, snapshot) {
                final author = snapshot.data;
                final isAnonymous = post.isAnonymous;
                
                return CircleAvatar(
                  radius: 20,
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  backgroundImage: !isAnonymous && author?.profileImageUrl != null
                      ? CachedNetworkImageProvider(author!.profileImageUrl!)
                      : null,
                  child: isAnonymous || author?.profileImageUrl == null
                      ? Icon(
                          Icons.person,
                          size: 20,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        )
                      : null,
                );
              },
            ),
            const SizedBox(width: 12),
            // 메인 콘텐츠 영역
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 제목
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          post.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (post.isAnonymous)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '익명',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  fontSize: 10,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // 작성자, 날짜, 추천/비추천, 댓글 정보
                  Row(
                    children: [
                      FutureBuilder(
                        future: userRepository.getUser(post.authorId),
                        builder: (context, snapshot) {
                          final authorName = post.isAnonymous
                              ? '익명'
                              : (snapshot.data?.name ?? post.authorName ?? '알 수 없음');
                          return Text(
                            authorName,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          );
                        },
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '·',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        dateFormat.format(post.createdAt),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(width: 8),
                      // 추천 수
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.thumb_up_outlined,
                            size: 14,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${post.likedBy.length}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 6),
                      // 비추천 수
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.thumb_down_outlined,
                            size: 14,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${post.dislikedBy.length}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 6),
                      // 댓글 수
                      StreamBuilder<int>(
                        stream: CommentRepository()
                            .getCommentsStream(post.id)
                            .map((comments) => comments.length),
                        builder: (context, snapshot) {
                          final commentCount = snapshot.data ?? 0;
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.comment_outlined,
                                size: 14,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '$commentCount',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontSize: 12,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // 이미지 썸네일 영역 (항상 고정 크기로 유지)
            const SizedBox(width: 12),
            SizedBox(
              width: 60,
              height: 60,
              child: hasImage
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: CachedNetworkImage(
                        imageUrl: post.imageUrls.first,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 60,
                          height: 60,
                          color: Colors.grey[200],
                          child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          width: 60,
                          height: 60,
                          color: Colors.grey[300],
                          child: const Icon(Icons.broken_image, size: 20),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// 레벨 게시판 내용 위젯 (상태 관리 분리)
class _LevelBoardContent extends StatefulWidget {
  final bool canViewAllLevels; // 매니저/관리자만 true
  final String userLevel;
  final List<String> levels;
  final bool isLeader; // 리더 여부

  const _LevelBoardContent({
    required this.canViewAllLevels,
    required this.userLevel,
    required this.levels,
    required this.isLeader,
  });

  @override
  State<_LevelBoardContent> createState() => _LevelBoardContentState();
}

class _LevelBoardContentState extends State<_LevelBoardContent> {
  late String _selectedLevel; // late로 선언하고 initState에서 초기화

  @override
  void initState() {
    super.initState();
    // userLevel이 유효한지 확인 후 설정 (안전하게 처리)
    try {
      // widget.levels가 비어있지 않고, userLevel이 유효한 경우
      if (widget.levels.isNotEmpty && 
          widget.userLevel.isNotEmpty && 
          widget.userLevel != 'null' && 
          widget.levels.contains(widget.userLevel)) {
        _selectedLevel = widget.userLevel;
      } else {
        // 기본값: widget.levels의 첫 번째 값 또는 'lv.1'
        _selectedLevel = widget.levels.isNotEmpty ? widget.levels.first : 'lv.1';
      }
    } catch (e) {
      // 예외 발생 시 기본값 사용
      _selectedLevel = widget.levels.isNotEmpty ? widget.levels.first : 'lv.1';
    }
    
    // 최종 검증: _selectedLevel이 widget.levels에 포함되어 있는지 확인
    if (!widget.levels.contains(_selectedLevel)) {
      _selectedLevel = widget.levels.isNotEmpty ? widget.levels.first : 'lv.1';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // 레벨 선택 드롭다운 (매니저 이상 권한만 표시)
        if (widget.canViewAllLevels)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: widget.levels.contains(_selectedLevel) ? _selectedLevel : widget.levels.first,
                    decoration: const InputDecoration(
                      labelText: '레벨 선택',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    items: widget.levels.map((level) {
                      return DropdownMenuItem<String>(
                        value: level,
                        child: Text(level),
                      );
                    }).toList(),
                    onChanged: (newLevel) {
                      if (newLevel != null && widget.levels.contains(newLevel)) {
                        setState(() {
                          _selectedLevel = newLevel;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
          )
        else
          // 리더 또는 일반 사용자는 본인 레벨만 표시
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.isLeader 
                      ? '${widget.userLevel} 리더 게시판'
                      : '현재 레벨: ${widget.userLevel}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ),
        // 게시글 목록
        Expanded(
          child: _BoardScreenState._buildLevelPostsList(context, _selectedLevel),
        ),
      ],
    );
  }
}

