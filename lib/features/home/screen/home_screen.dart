import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../class/repository/class_repository.dart';
import '../../class/model/class_model.dart';
import '../../board/repository/post_repository.dart';
import '../../board/repository/comment_repository.dart';
import '../../board/model/post_model.dart';

/// 홈 화면 (대시보드)
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '홈',
        showBackButton: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 상단 영역 (Hero Section)
            _buildHeroSection(context, currentUser),
            const SizedBox(height: 24),
            
            // 지점 선택 안내 (지점이 없는 경우)
            if (currentUser?.branchId == null)
              _buildBranchSelectionCard(context),
            if (currentUser?.branchId == null) const SizedBox(height: 24),
            
            // 통계 카드 (2x2 그리드)
            if (currentUser != null) ...[
              _buildStatsGrid(context, currentUser),
              const SizedBox(height: 24),
            ],
            
            // 최근 활동
            if (currentUser != null) ...[
              _buildRecentActivity(context, currentUser),
              const SizedBox(height: 24),
            ],
            
            // 추천 콘텐츠
            if (currentUser != null) ...[
              _buildRecommendedContent(context, currentUser),
              const SizedBox(height: 24),
            ],
            
            // 빠른 액션
            if (currentUser != null) ...[
              _buildQuickActions(context, currentUser),
              const SizedBox(height: 24),
            ],
            
            // 내 클래스 목록
            if (currentUser != null) ...[
              _buildMyClassesSection(context, currentUser),
            ],
          ],
        ),
      ),
    );
  }

  /// 상단 영역 (Hero Section)
  Widget _buildHeroSection(BuildContext context, currentUser) {
    final now = DateTime.now();
    final hour = now.hour;
    String greeting;
    IconData greetingIcon;
    
    if (hour < 12) {
      greeting = '좋은 아침';
      greetingIcon = Icons.wb_sunny;
    } else if (hour < 18) {
      greeting = '좋은 오후';
      greetingIcon = Icons.wb_twilight;
    } else {
      greeting = '좋은 저녁';
      greetingIcon = Icons.nightlight_round;
    }
    
    // 요일을 한국어로 변환
    final weekdays = ['월요일', '화요일', '수요일', '목요일', '금요일', '토요일', '일요일'];
    final weekday = weekdays[now.weekday - 1];
    final dateText = '${now.year}년 ${now.month.toString().padLeft(2, '0')}월 ${now.day.toString().padLeft(2, '0')}일 $weekday';
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  greetingIcon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currentUser != null 
                            ? '$greeting, ${currentUser.name}님!'
                            : greeting,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateText,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// 지점 선택 카드
  Widget _buildBranchSelectionCard(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
                const SizedBox(width: 8),
                Text(
                  '지점을 선택해주세요',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '서비스를 이용하시려면 지점을 선택해야 합니다.',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onErrorContainer,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                context.push('/branch-select');
              },
              child: const Text('지점 선택하기'),
            ),
          ],
        ),
      ),
    );
  }

  /// 통계 카드 그리드 (2x2)
  Widget _buildStatsGrid(BuildContext context, currentUser) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '요약',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            _buildStatCard(
              context,
              icon: Icons.event_available,
              title: '이번 주 출석',
              value: '0%',
              subtitle: '',
              color: Theme.of(context).colorScheme.primary,
            ),
            _buildStatCard(
              context,
              icon: Icons.class_,
              title: '참여 클래스',
              value: '0',
              subtitle: '',
              color: Theme.of(context).colorScheme.primary,
              stream: ClassRepository().getUserClassesStream(currentUser.id).map((classes) => classes.length),
            ),
            _buildStatCard(
              context,
              icon: Icons.article_outlined,
              title: '오늘 게시글',
              value: '0',
              subtitle: '',
              color: Theme.of(context).colorScheme.primary,
            ),
            _buildStatCard(
              context,
              icon: Icons.schedule,
              title: '다음 수업',
              value: '--',
              subtitle: '',
              color: Theme.of(context).colorScheme.primary,
            ),
          ],
        ),
      ],
    );
  }

  /// 통계 카드
  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
    Stream<int>? stream,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: stream != null
            ? StreamBuilder<int>(
                stream: stream,
                builder: (context, snapshot) {
                  final count = snapshot.data ?? 0;
                  return _buildStatContent(
                    context,
                    icon: icon,
                    title: title,
                    value: count.toString(),
                    subtitle: subtitle,
                    color: color,
                  );
                },
              )
            : _buildStatContent(
                context,
                icon: icon,
                title: title,
                value: value,
                subtitle: subtitle,
                color: color,
              ),
      ),
    );
  }

  Widget _buildStatContent(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '$title $subtitle',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 최근 활동
  Widget _buildRecentActivity(BuildContext context, currentUser) {
    final postRepository = PostRepository();
    final branchId = currentUser.branchId;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '최근 활동',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            TextButton(
              onPressed: () {
                context.go('/board');
              },
              child: const Text('더보기'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (branchId != null)
          StreamBuilder<List<PostModel>>(
            stream: postRepository.getPostsStream(
              type: 'branch',
              branchId: branchId,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                );
              }
              
              final posts = snapshot.data ?? [];
              final recentPosts = posts.take(3).toList();
              
              if (recentPosts.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Center(
                      child: Text(
                        '최근 게시글이 없습니다',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ),
                );
              }
              
              return Column(
                children: recentPosts.map((post) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        child: Icon(
                          Icons.article,
                          size: 20,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        post.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        DateFormat('MM/dd HH:mm').format(post.createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.thumb_up_outlined,
                            size: 16,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${post.likedBy.length}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      onTap: () {
                        context.push(
                          AppRouter.postDetailPath,
                          extra: {'postId': post.id},
                        );
                      },
                    ),
                  );
                }).toList(),
              );
            },
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  '지점을 선택하면 최근 활동을 볼 수 있습니다',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 추천 콘텐츠
  Widget _buildRecommendedContent(BuildContext context, currentUser) {
    final postRepository = PostRepository();
    final branchId = currentUser.branchId;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '인기 게시글',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        if (branchId != null)
          StreamBuilder<List<PostModel>>(
            stream: postRepository.getPostsStream(
              type: 'branch',
              branchId: branchId,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                );
              }
              
              final posts = snapshot.data ?? [];
              // 추천 수가 많은 순으로 정렬
              final popularPosts = posts.where((p) => p.likedBy.isNotEmpty).toList()
                ..sort((a, b) => b.likedBy.length.compareTo(a.likedBy.length));
              final topPosts = popularPosts.take(3).toList();
              
              if (topPosts.isEmpty) {
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Center(
                      child: Text(
                        '인기 게시글이 없습니다',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ),
                );
              }
              
              return Column(
                children: topPosts.map((post) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      onTap: () {
                        context.push(
                          AppRouter.postDetailPath,
                          extra: {'postId': post.id},
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    post.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                if (post.isAnonymous)
                                  Container(
                                    margin: const EdgeInsets.only(left: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).colorScheme.surfaceVariant,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      '익명',
                                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                            fontSize: 10,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  Icons.thumb_up,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${post.likedBy.length}',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Icon(
                                  Icons.comment_outlined,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 4),
                                StreamBuilder<int>(
                                  stream: CommentRepository()
                                      .getCommentsStream(post.id)
                                      .map((comments) => comments.length),
                                  builder: (context, snapshot) {
                                    final count = snapshot.data ?? 0;
                                    return Text(
                                      '$count',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            fontSize: 14,
                                          ),
                                    );
                                  },
                                ),
                                const Spacer(),
                                Text(
                                  DateFormat('MM/dd HH:mm').format(post.createdAt),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Text(
                  '지점을 선택하면 인기 게시글을 볼 수 있습니다',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 빠른 액션
  Widget _buildQuickActions(BuildContext context, currentUser) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '빠른 액션',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Card(
                child: InkWell(
                  onTap: () {
                    context.push(AppRouter.attendanceCheckPath);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_available,
                          size: 32,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '출석 체크',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Card(
                child: InkWell(
                  onTap: () {
                    if (currentUser.branchId != null) {
                      context.push(
                        AppRouter.postCreatePath,
                        extra: {
                          'type': 'branch',
                          'branchId': currentUser.branchId,
                        },
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('지점을 먼저 선택해주세요')),
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        Icon(
                          Icons.edit_note,
                          size: 32,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '글쓰기',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 내 클래스 섹션
  Widget _buildMyClassesSection(BuildContext context, currentUser) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '내 클래스',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            TextButton(
              onPressed: () {
                context.go('/class-list');
              },
              child: const Text('전체보기'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildMyClassesList(context, currentUser),
      ],
    );
  }

  /// 참여 중인 클래스 목록 위젯
  Widget _buildMyClassesList(BuildContext context, currentUser) {
    final repository = ClassRepository();
    final isLeader = currentUser.isLeader;

    // 리더인 경우 멤버 클래스와 리더 클래스를 합쳐서 표시
    if (isLeader) {
      return StreamBuilder<List<ClassModel>>(
        stream: repository.getUserClassesStream(currentUser.id),
        builder: (context, memberSnapshot) {
          if (memberSnapshot.connectionState == ConnectionState.waiting) {
            return const Card(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Center(child: CircularProgressIndicator()),
              ),
            );
          }

          final memberClasses = memberSnapshot.data ?? [];

            return StreamBuilder<List<ClassModel>>(
              stream: repository.getLeaderClassesStream(currentUser.id),
            builder: (context, leaderSnapshot) {
              if (leaderSnapshot.connectionState == ConnectionState.waiting) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                );
              }

              if (memberSnapshot.hasError || leaderSnapshot.hasError) {
                return Card(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      '오류: ${memberSnapshot.hasError ? memberSnapshot.error : leaderSnapshot.error}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                );
              }

              final leaderClasses = leaderSnapshot.data ?? [];

              // 멤버 클래스와 리더 클래스를 합치고 중복 제거
              final allClasses = <ClassModel>[
                ...memberClasses,
                ...leaderClasses,
              ];
              final uniqueClasses = <String, ClassModel>{
                for (var cls in allClasses) cls.id: cls
              }.values.toList();

              return _buildClassesList(context, uniqueClasses, currentUser.id);
            },
          );
        },
      );
    }

    // 일반 멤버인 경우
    return StreamBuilder<List<ClassModel>>(
      stream: repository.getUserClassesStream(currentUser.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                '오류: ${snapshot.error}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onErrorContainer,
                ),
              ),
            ),
          );
        }

        final classes = snapshot.data ?? [];
        return _buildClassesList(context, classes, currentUser.id);
      },
    );
  }

  /// 클래스 목록 표시 위젯
  Widget _buildClassesList(BuildContext context, List<ClassModel> classes, String userId) {
    final displayClasses = classes.take(3).toList();

    if (classes.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(
                Icons.class_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                '참여 중인 클래스가 없습니다',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  context.go('/class-list');
                },
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('클래스 신청하기'),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        ...displayClasses.map((classItem) {
          final isLeader = classItem.leaderId == userId;
          return Card(
            margin: const EdgeInsets.only(bottom: 8.0),
            child: ListTile(
              leading: classItem.imageUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: CachedNetworkImage(
                        imageUrl: classItem.imageUrl!,
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          width: 50,
                          height: 50,
                          color: Theme.of(context).colorScheme.surfaceVariant,
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        ),
                        errorWidget: (context, url, error) => CircleAvatar(
                          radius: 25,
                          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                          child: Icon(
                            Icons.class_,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    )
                  : CircleAvatar(
                      radius: 25,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        Icons.class_,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(classItem.name),
                  ),
                  if (isLeader)
                    Chip(
                      label: const Text('리더'),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      labelStyle: const TextStyle(fontSize: 10),
                      backgroundColor: Colors.blue.shade100,
                    ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Chip(
                    label: Text(classItem.level),
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                  ),
                  if (classItem.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      classItem.description!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '멤버 ${classItem.memberIds.length}명',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              onTap: () {
                context.push(
                  AppRouter.classDetailPath,
                  extra: {'classId': classItem.id},
                );
              },
            ),
          );
        }).toList(),
        if (classes.length > 3)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Center(
              child: TextButton(
                onPressed: () {
                  context.go('/class-list');
                },
                child: Text('+ ${classes.length - 3}개 더 보기'),
              ),
            ),
          ),
      ],
    );
  }
}
