import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/widgets/back_button_handler.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/repository/user_repository.dart';
import '../../auth/provider/branch_list_provider.dart';
import '../../auth/viewmodel/login_viewmodel.dart';

/// 지점 선택 화면
class BranchSelectScreen extends ConsumerStatefulWidget {
  const BranchSelectScreen({super.key});

  @override
  ConsumerState<BranchSelectScreen> createState() => _BranchSelectScreenState();
}

class _BranchSelectScreenState extends ConsumerState<BranchSelectScreen> {
  String? _selectedBranchId;
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    final branchesAsync = ref.watch(branchListProvider);
    final currentUserAsync = ref.watch(currentUserProvider);

    return BackButtonHandler(
      onBackPressed: () {
        // 뒤로가기 시 로그아웃 처리 (지점 선택은 필수)
        _handleLogout();
      },
      child: Scaffold(
        appBar: AppBarWithProfile(
          title: '지점 선택',
          showBackButton: false, // 뒤로가기 대신 로그아웃 처리
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                // 안내 문구
                Text(
                  '지점을 선택해주세요',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '언어 교환 스터디 모임에 참여할 지점을 선택하세요',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // 지점 목록
                branchesAsync.when(
                  data: (branches) {
                    if (branches.isEmpty) {
                      return const Center(
                        child: Text('등록된 지점이 없습니다'),
                      );
                    }
                    return Column(
                      children: branches.map((branch) {
                        final isSelected = _selectedBranchId == branch.id;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12.0),
                          color: isSelected
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _selectedBranchId = branch.id;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  Icon(
                                    isSelected
                                        ? Icons.radio_button_checked
                                        : Icons.radio_button_unchecked,
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : null,
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          branch.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          branch.address,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  error: (error, stack) => Center(
                    child: Column(
                      children: [
                        Text(
                          '지점 목록을 불러올 수 없습니다',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton(
                          onPressed: () {
                            ref.invalidate(branchListProvider);
                          },
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // 확인 버튼
                currentUserAsync.when(
                  data: (currentUser) {
                    if (currentUser == null) {
                      return const SizedBox.shrink();
                    }
                    return FilledButton(
                      onPressed: _isSubmitting || _selectedBranchId == null
                          ? null
                          : () => _handleBranchSelection(currentUser.id),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Text(
                              '확인',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (error, stack) => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 지점 선택 처리
  Future<void> _handleBranchSelection(String userId) async {
    if (_selectedBranchId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('지점을 선택해주세요')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final userRepository = UserRepository();
      await userRepository.selectBranch(userId, _selectedBranchId!);

      // 사용자 정보 새로고침
      ref.invalidate(currentUserProvider);

      if (mounted) {
        // 홈으로 이동
        context.go('/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('지점 선택 실패: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  /// 로그아웃 처리
  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('로그아웃'),
        content: const Text('지점 선택을 취소하고 로그아웃하시겠습니까?'),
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

    if (confirmed == true && mounted) {
      final loginViewModel = ref.read(loginViewModelProvider.notifier);
      await loginViewModel.logout();
      if (mounted) {
        context.go('/login');
      }
    }
  }
}

