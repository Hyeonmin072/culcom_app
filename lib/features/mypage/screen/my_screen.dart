import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/viewmodel/login_viewmodel.dart';
import '../../branch/repository/branch_repository.dart';
import '../../branch/model/branch_model.dart';
import '../../class/repository/class_repository.dart';
import '../../class/model/class_model.dart';

/// 마이페이지 화면
class MyScreen extends ConsumerWidget {
  const MyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        // 이전 화면으로 이동
        if (context.canPop()) {
          context.pop();
        } else {
          // 뒤로 갈 화면이 없으면 홈으로 이동
          context.go('/home');
        }
      },
      child: Scaffold(
        appBar: AppBarWithProfile(
          title: '마이페이지',
          showBackButton: true,
          onBackPressed: () {
            // 이전 화면으로 이동
            if (context.canPop()) {
              context.pop();
            } else {
              // 뒤로 갈 화면이 없으면 홈으로 이동
              context.go('/home');
            }
          },
        ),
        body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // 프로필 정보 카드
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // 프로필 아이콘/사진
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      backgroundImage: currentUser?.profileImageUrl != null
                          ? CachedNetworkImageProvider(currentUser!.profileImageUrl!)
                          : null,
                      child: currentUser?.profileImageUrl == null
                          ? Icon(
                              Icons.person,
                              size: 40,
                              color: Theme.of(context).colorScheme.onPrimaryContainer,
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    // 사용자 이름
                    if (currentUser != null)
                      Text(
                        currentUser.name,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    const SizedBox(height: 4),
                    // 이메일
                    if (currentUser != null)
                      Text(
                        currentUser.email,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    const SizedBox(height: 16),
                    // 지점 정보
                    if (currentUser?.branchId != null)
                      FutureBuilder<BranchModel?>(
                        key: ValueKey(currentUser!.branchId), // branchId가 변경되면 재빌드
                        future: BranchRepository().getBranch(currentUser.branchId!),
                        builder: (context, snapshot) {
                          final branchId = currentUser.branchId!;
                          
                          // 디버깅 로그
                          if (kDebugMode) {
                            debugPrint('지점 정보 로딩 상태: ${snapshot.connectionState}');
                            debugPrint('지점 ID: $branchId');
                            if (snapshot.hasError) {
                              debugPrint('지점 로딩 에러: ${snapshot.error}');
                            }
                            if (snapshot.hasData) {
                              debugPrint('지점 데이터: ${snapshot.data?.name}');
                            }
                          }
                          
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Chip(
                              label: Text('지점: 불러오는 중...'),
                              avatar: Icon(Icons.location_on, size: 18),
                            );
                          }
                          if (snapshot.hasError) {
                            // 에러 발생 시 에러 메시지 표시
                            if (kDebugMode) {
                              debugPrint('지점 로딩 에러 상세: ${snapshot.error}');
                            }
                            return Chip(
                              label: Text('지점: 오류 발생 (${snapshot.error})'),
                              avatar: const Icon(Icons.error, size: 18),
                            );
                          }
                          final branch = snapshot.data;
                          if (branch == null) {
                            // branchId는 있지만 해당 지점 문서가 없는 경우
                            if (kDebugMode) {
                              debugPrint('지점 문서가 존재하지 않음: branchId=$branchId');
                            }
                            return Chip(
                              label: Text('지점: 존재하지 않음 (ID: $branchId)'),
                              avatar: const Icon(Icons.location_off, size: 18),
                            );
                          }
                          // 정상적으로 지점 이름 표시
                          return Chip(
                            label: Text('지점: ${branch.name}'),
                            avatar: const Icon(Icons.location_on, size: 18),
                          );
                        },
                      )
                    else
                      Chip(
                        label: const Text('지점: 미선택'),
                        avatar: const Icon(Icons.location_off, size: 18),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // 내 클래스 섹션
            if (currentUser != null) ...[
              _buildMyClassesSection(context, currentUser),
              const SizedBox(height: 24),
            ],
            // 메뉴 목록
            _buildMenuSection(
              context,
              title: '내 정보',
              items: [
                _MenuItem(
                  icon: Icons.edit,
                  title: '프로필 수정',
                  onTap: () {
                    context.push('/profile-edit');
                  },
                ),
                _MenuItem(
                  icon: Icons.location_on,
                  title: '지점 변경',
                  subtitle: '관리자에게 문의하세요',
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('지점 변경은 관리자에게 문의해주세요')),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildMenuSection(
              context,
              title: '기타',
              items: [
                if (currentUser?.isAdmin ?? false)
                  _MenuItem(
                    icon: Icons.admin_panel_settings,
                    title: '관리자',
                    onTap: () {
                      context.go('/admin');
                    },
                  ),
                _MenuItem(
                  icon: Icons.settings,
                  title: '설정',
                  onTap: () {
                    // TODO: 설정 화면
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('설정 기능은 준비 중입니다')),
                    );
                  },
                ),
                _MenuItem(
                  icon: Icons.logout,
                  title: '로그아웃',
                  isDestructive: true,
                  onTap: () async {
                    final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('로그아웃'),
                        content: const Text('정말 로그아웃하시겠습니까?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            child: const Text('취소'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text('로그아웃'),
                          ),
                        ],
                      ),
                    );

                    if (confirmed == true && context.mounted) {
                      try {
                        // 로그아웃 실행
                        final viewModel = ref.read(loginViewModelProvider.notifier);
                        await viewModel.logout();
                        
                        // 화면 이동을 먼저 수행 (provider dispose 전에)
                        if (context.mounted) {
                          // 로그인 페이지로 이동 (모든 이전 경로 제거)
                          while (context.canPop()) {
                            context.pop();
                          }
                          context.go('/login');
                        }
                        
                        // 화면 이동 후 provider 상태 초기화 (에러 무시)
                        try {
                          ref.invalidate(currentUserProvider);
                        } catch (_) {
                          // Provider가 이미 dispose된 경우 무시
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('로그아웃 중 오류가 발생했습니다: ${e.toString()}'),
                            ),
                          );
                        }
                      }
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildMenuSection(
    BuildContext context, {
    required String title,
    required List<_MenuItem> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ),
        Card(
          child: Column(
            children: items.map((item) {
              final isLast = items.last == item;
              return ListTile(
                leading: Icon(
                  item.icon,
                  color: item.isDestructive
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
                title: Text(
                  item.title,
                  style: item.isDestructive
                      ? TextStyle(color: Theme.of(context).colorScheme.error)
                      : null,
                ),
                subtitle: item.subtitle != null ? Text(item.subtitle!) : null,
                trailing: const Icon(Icons.chevron_right),
                onTap: item.onTap,
                shape: isLast
                    ? null
                    : Border(
                        bottom: BorderSide(
                          color: Theme.of(context).dividerColor,
                          width: 0.5,
                        ),
                      ),
              );
            }).toList(),
          ),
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
                context.go(AppRouter.classListPath);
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

  /// 내 클래스 목록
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
                  context.go(AppRouter.classListPath);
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
      children: classes.map((classItem) {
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
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool isDestructive;
  final VoidCallback onTap;

  _MenuItem({
    required this.icon,
    required this.title,
    this.subtitle,
    this.isDestructive = false,
    required this.onTap,
  });
}

