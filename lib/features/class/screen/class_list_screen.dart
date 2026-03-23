import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../model/class_model.dart';
import '../repository/class_repository.dart';
import '../../auth/provider/auth_state_provider.dart';

/// 클래스 목록 화면 (멤버용)
class ClassListScreen extends ConsumerStatefulWidget {
  const ClassListScreen({super.key});

  @override
  ConsumerState<ClassListScreen> createState() => _ClassListScreenState();
}

class _ClassListScreenState extends ConsumerState<ClassListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;
    final repository = ClassRepository();

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '클래스',
        showBackButton: false, // 하단 탭에서 접근하므로 뒤로가기 불필요
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: '전체 클래스'),
              Tab(text: '내 클래스'),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 전체 클래스 탭
          _buildAllClassesTab(repository, currentUser),
          // 내 클래스 탭
          _buildMyClassesTab(repository, currentUser),
        ],
      ),
    );
  }

  /// 전체 클래스 탭
  Widget _buildAllClassesTab(ClassRepository repository, currentUser) {
    // 관리자는 모든 지점의 클래스를 볼 수 있도록 branchId를 null로 설정
    final branchId = currentUser?.isAdmin == true ? null : currentUser?.branchId;
    
    return StreamBuilder<List<ClassModel>>(
      stream: repository.getClassesStream(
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

        final classes = snapshot.data ?? [];

        if (classes.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.class_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  '등록된 클래스가 없습니다',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: classes.length,
          itemBuilder: (context, index) {
            final classItem = classes[index];
            return _buildClassCard(context, classItem, currentUser?.id ?? '');
          },
        );
      },
    );
  }

  /// 내 클래스 탭
  Widget _buildMyClassesTab(ClassRepository repository, currentUser) {
    if (currentUser == null) {
      return const Center(child: Text('로그인이 필요합니다'));
    }

    // 리더인 경우 멤버 클래스와 리더 클래스를 합쳐서 표시
    if (currentUser.isLeader) {
      return StreamBuilder<List<ClassModel>>(
        stream: repository.getUserClassesStream(currentUser.id),
        builder: (context, memberSnapshot) {
          if (memberSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final memberClasses = memberSnapshot.data ?? [];

          return StreamBuilder<List<ClassModel>>(
            stream: repository.getLeaderClassesStream(currentUser.id),
            builder: (context, leaderSnapshot) {
              if (leaderSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (memberSnapshot.hasError || leaderSnapshot.hasError) {
                return Center(
                  child: Text('오류: ${memberSnapshot.hasError ? memberSnapshot.error : leaderSnapshot.error}'),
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

              if (uniqueClasses.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.class_outlined,
                        size: 64,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '참여 중인 클래스가 없습니다',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () {
                          _tabController.animateTo(0);
                        },
                        icon: const Icon(Icons.search),
                        label: const Text('클래스 찾아보기'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: uniqueClasses.length,
                itemBuilder: (context, index) {
                  final classItem = uniqueClasses[index];
                  final isLeader = classItem.leaderId == currentUser.id;
                  return _buildClassCard(context, classItem, currentUser.id, isLeader: isLeader);
                },
              );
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
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('오류: ${snapshot.error}'),
          );
        }

        final classes = snapshot.data ?? [];

        if (classes.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.class_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  '참여 중인 클래스가 없습니다',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () {
                    _tabController.animateTo(0);
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('클래스 찾아보기'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: classes.length,
          itemBuilder: (context, index) {
            final classItem = classes[index];
            return _buildClassCard(context, classItem, currentUser.id);
          },
        );
      },
    );
  }

  Widget _buildClassCard(BuildContext context, ClassModel classItem, String userId, {bool isLeader = false}) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;
    final isMember = classItem.memberIds.contains(userId);
    final isManager = currentUser?.isManager ?? false;
    final isAdmin = currentUser?.isAdmin ?? false;
    final repository = ClassRepository();
    
    // 리더 여부 확인 (파라미터로 받거나 클래스의 leaderId로 확인)
    final isClassLeader = isLeader || classItem.leaderId == userId;
    
    // 사용자의 신청 상태 확인
    return StreamBuilder<Map<String, String>>(
      stream: repository.getUserApplicationsStream(userId),
      builder: (context, appSnapshot) {
        final applications = appSnapshot.data ?? {};
        final applicationStatus = applications[classItem.id]; // 'pending', 'accepted', 'rejected', null

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () {
              context.push(
                AppRouter.classDetailPath,
                extra: {'classId': classItem.id},
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 클래스 이미지 및 정보
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 클래스 이미지
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: classItem.imageUrl != null
                            ? CachedNetworkImage(
                                imageUrl: classItem.imageUrl!,
                                width: 80,
                                height: 80,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  width: 80,
                                  height: 80,
                                  color: Theme.of(context).colorScheme.surfaceVariant,
                                  child: const Center(child: CircularProgressIndicator()),
                                ),
                                errorWidget: (context, url, error) {
                                  return Container(
                                    width: 80,
                                    height: 80,
                                    color: Theme.of(context).colorScheme.surfaceVariant,
                                    child: Icon(
                                      Icons.class_,
                                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    ),
                                  );
                                },
                              )
                            : Container(
                                width: 80,
                                height: 80,
                                color: Theme.of(context).colorScheme.surfaceVariant,
                                child: Icon(
                                  Icons.class_,
                                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      // 클래스 정보
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    classItem.name,
                                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                // 상태 표시 (참여 중, 신청 대기 중, 리더)
                                if (isClassLeader)
                                  Chip(
                                    label: const Text('리더'),
                                    avatar: const Icon(Icons.person, size: 16),
                                    backgroundColor: Colors.blue.shade100,
                                    labelStyle: const TextStyle(fontSize: 12),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                  )
                                else if (isMember)
                                  Chip(
                                    label: const Text('참여 중'),
                                    avatar: const Icon(Icons.check_circle, size: 16),
                                    backgroundColor: Colors.green.shade100,
                                    labelStyle: const TextStyle(fontSize: 12),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                  )
                                else if (applicationStatus == 'pending')
                                  Chip(
                                    label: const Text('신청 대기'),
                                    avatar: const Icon(Icons.hourglass_empty, size: 16),
                                    backgroundColor: Colors.orange.shade100,
                                    labelStyle: const TextStyle(fontSize: 12),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                  )
                                else if (applicationStatus == 'rejected')
                                  Chip(
                                    label: const Text('거절됨'),
                                    avatar: const Icon(Icons.cancel, size: 16),
                                    backgroundColor: Colors.red.shade100,
                                    labelStyle: const TextStyle(fontSize: 12),
                                    padding: EdgeInsets.zero,
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Chip(
                              label: Text(classItem.level),
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                            ),
                            if (classItem.description != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                classItem.description!,
                                style: Theme.of(context).textTheme.bodyMedium,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 멤버 수 및 액션 버튼
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '멤버 ${classItem.memberIds.length}명',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      if (!isMember && !isManager && !isAdmin)
                        // 매니저/관리자는 클래스 신청 불가
                        if (applicationStatus == null || applicationStatus == 'rejected')
                          FilledButton(
                            onPressed: () async {
                              try {
                                await repository.applyToClass(
                                  classId: classItem.id,
                                  userId: userId,
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('클래스 신청이 완료되었습니다'),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(e.toString().replaceAll('Exception: ', '')),
                                    ),
                                  );
                                }
                              }
                            },
                            child: const Text('신청하기'),
                          )
                        else if (applicationStatus == 'pending')
                          OutlinedButton.icon(
                            onPressed: null,
                            icon: const Icon(Icons.hourglass_empty, size: 16),
                            label: const Text('신청 대기 중'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.orange,
                            ),
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

