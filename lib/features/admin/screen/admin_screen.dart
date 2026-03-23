import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/provider/branch_list_provider.dart';
import '../../auth/repository/user_repository.dart';
import '../../branch/repository/branch_repository.dart';
import '../../branch/model/branch_model.dart';
import '../provider/user_list_provider.dart';

/// 관리자 화면 (유저 권한 관리)
class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> with SingleTickerProviderStateMixin {
  final UserRepository _userRepository = UserRepository();
  String _searchQuery = '';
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

    return currentUserAsync.when(
      data: (currentUser) {
        if (currentUser == null || !currentUser.isAdmin) {
          return Scaffold(
            appBar: AppBarWithProfile(
              title: '관리자',
              showBackButton: true,
            ),
            body: const Center(
              child: Text('관리자 권한이 필요합니다'),
            ),
          );
        }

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
              title: '관리자',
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
              actions: [
                // 매니저/관리자용 출석 현황 버튼
                Builder(
                  builder: (context) {
                    final currentUser = ref.read(currentUserProvider).value;
                    if (currentUser != null && (currentUser.isManager || currentUser.isAdmin)) {
                      return IconButton(
                        icon: const Icon(Icons.event_available),
                        tooltip: '출석 현황',
                        onPressed: () {
                          context.push('/attendance-status');
                        },
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: TabBar(
                  controller: _tabController,
                  tabs: const [
                    Tab(text: '사용자 관리'),
                    Tab(text: '지점 관리'),
                  ],
                ),
              ),
            ),
            body: TabBarView(
              controller: _tabController,
              children: [
                // 사용자 관리 탭
                _buildUserManagementTab(),
                // 지점 관리 탭
                _buildBranchManagementTab(),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(
        appBar: AppBarWithProfile(title: '관리자'),
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: const AppBarWithProfile(title: '관리자'),
        body: Center(child: Text('오류: $error')),
      ),
    );
  }

  /// 사용자 관리 탭
  Widget _buildUserManagementTab() {
    return Column(
      children: [
        // 검색 바
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            decoration: const InputDecoration(
              labelText: '사용자 검색 (이름, 이메일)',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
        ),
        // 사용자 목록
        Expanded(
          child: _buildUserList(),
        ),
      ],
    );
  }

  Widget _buildUserList() {
    final usersAsync = ref.watch(userListProvider);

    return usersAsync.when(
      data: (users) {
        if (users.isEmpty) {
          return const Center(
            child: Text('사용자가 없습니다'),
          );
        }

        // 검색 필터링
        final filteredUsers = _searchQuery.isEmpty
            ? users
            : users.where((user) {
                final query = _searchQuery.toLowerCase();
                return user.name.toLowerCase().contains(query) ||
                    user.email.toLowerCase().contains(query);
              }).toList();

        return ListView.builder(
          padding: const EdgeInsets.all(16.0),
          itemCount: filteredUsers.length,
          itemBuilder: (context, index) {
            final user = filteredUsers[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8.0),
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(user.name[0]),
                ),
                title: Text(user.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.email),
                    const SizedBox(height: 4),
                    Text('레벨: ${user.level}'),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 레벨 선택
                    DropdownButton<String>(
                      value: user.level,
                      items: const [
                        DropdownMenuItem(value: 'lv.1', child: Text('lv.1')),
                        DropdownMenuItem(value: 'lv.2', child: Text('lv.2')),
                        DropdownMenuItem(value: 'lv.3', child: Text('lv.3')),
                        DropdownMenuItem(value: 'lv.4', child: Text('lv.4')),
                        DropdownMenuItem(value: 'lv.5', child: Text('lv.5')),
                      ],
                      onChanged: (newLevel) {
                        if (newLevel != null && newLevel != user.level) {
                          _updateUserLevel(user.id, newLevel);
                        }
                      },
                    ),
                    const SizedBox(width: 8),
                    // 권한 선택
                    DropdownButton<String>(
                      value: user.role,
                      items: const [
                        DropdownMenuItem(value: 'member', child: Text('멤버')),
                        DropdownMenuItem(value: 'leader', child: Text('리더')),
                        DropdownMenuItem(value: 'manager', child: Text('매니저')),
                        DropdownMenuItem(value: 'admin', child: Text('관리자')),
                      ],
                      onChanged: (newRole) {
                        if (newRole != null && newRole != user.role) {
                          _updateUserRole(user.id, newRole);
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('오류: $error')),
    );
  }

  Future<void> _updateUserRole(String userId, String newRole) async {
    try {
      await _userRepository.updateUserRole(userId, newRole);
      
      if (mounted) {
        final user = await _userRepository.getUser(userId);
        if (user != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${user.name}님의 권한이 ${_getRoleName(newRole)}로 변경되었습니다')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('권한 변경 실패: $e')),
        );
      }
    }
  }

  Future<void> _updateUserLevel(String userId, String newLevel) async {
    try {
      await _userRepository.updateUserLevel(userId, newLevel);
      
      if (mounted) {
        final user = await _userRepository.getUser(userId);
        if (user != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${user.name}님의 레벨이 $newLevel로 변경되었습니다')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('레벨 변경 실패: $e')),
        );
      }
    }
  }

  String _getRoleName(String role) {
    switch (role) {
      case 'member':
        return '멤버';
      case 'leader':
        return '리더';
      case 'manager':
        return '매니저';
      case 'admin':
        return '관리자';
      default:
        return role;
    }
  }

  /// 지점 관리 탭
  Widget _buildBranchManagementTab() {
    final branchesAsync = ref.watch(branchListProvider);

    return Column(
      children: [
        // 지점 추가 버튼
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: FilledButton.icon(
            onPressed: () => _showCreateBranchDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('새 지점 추가'),
          ),
        ),
        // 지점 목록
        Expanded(
          child: branchesAsync.when(
            data: (branches) {
              if (branches.isEmpty) {
                return const Center(
                  child: Text('등록된 지점이 없습니다'),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: branches.length,
                itemBuilder: (context, index) {
                  final branch = branches[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8.0),
                    child: ListTile(
                      leading: const Icon(Icons.location_on),
                      title: Text(branch.name),
                      subtitle: Text(branch.address),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            tooltip: '수정',
                            onPressed: () => _showEditBranchDialog(context, branch),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            tooltip: '삭제',
                            color: Theme.of(context).colorScheme.error,
                            onPressed: () => _showDeleteBranchDialog(context, branch),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(child: Text('오류: $error')),
          ),
        ),
      ],
    );
  }

  /// 지점 생성 다이얼로그
  void _showCreateBranchDialog(BuildContext context) {
    final nameController = TextEditingController();
    final addressController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('새 지점 추가'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: '지점 이름',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  labelText: '주소',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              nameController.dispose();
              addressController.dispose();
              Navigator.of(context).pop();
            },
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameController.text.isEmpty || addressController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('지점 이름과 주소를 입력해주세요')),
                );
                return;
              }

              try {
                final repository = BranchRepository();
                await repository.createBranch(
                  name: nameController.text.trim(),
                  address: addressController.text.trim(),
                );

                nameController.dispose();
                addressController.dispose();

                if (mounted) {
                  Navigator.of(context).pop();
                  ref.invalidate(branchListProvider);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('지점이 추가되었습니다')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('지점 추가 실패: $e')),
                  );
                }
              }
            },
            child: const Text('추가'),
          ),
        ],
      ),
    );
  }

  /// 지점 수정 다이얼로그
  void _showEditBranchDialog(BuildContext context, BranchModel branch) {
    final nameController = TextEditingController(text: branch.name);
    final addressController = TextEditingController(text: branch.address);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('지점 수정'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: '지점 이름',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: addressController,
                decoration: const InputDecoration(
                  labelText: '주소',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              nameController.dispose();
              addressController.dispose();
              Navigator.of(context).pop();
            },
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameController.text.isEmpty || addressController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('지점 이름과 주소를 입력해주세요')),
                );
                return;
              }

              try {
                final repository = BranchRepository();
                await repository.updateBranch(
                  branchId: branch.id,
                  name: nameController.text.trim(),
                  address: addressController.text.trim(),
                );

                nameController.dispose();
                addressController.dispose();

                if (mounted) {
                  Navigator.of(context).pop();
                  ref.invalidate(branchListProvider);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('지점 정보가 수정되었습니다')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('지점 수정 실패: $e')),
                  );
                }
              }
            },
            child: const Text('수정'),
          ),
        ],
      ),
    );
  }

  /// 지점 삭제 확인 다이얼로그
  void _showDeleteBranchDialog(BuildContext context, BranchModel branch) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('지점 삭제'),
        content: Text('${branch.name} 지점을 삭제하시겠습니까?\n이 작업은 되돌릴 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                final repository = BranchRepository();
                await repository.deleteBranch(branch.id);

                if (mounted) {
                  Navigator.of(context).pop();
                  ref.invalidate(branchListProvider);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('지점이 삭제되었습니다')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('지점 삭제 실패: $e')),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }
}

