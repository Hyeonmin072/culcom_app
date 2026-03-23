import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../features/auth/provider/auth_state_provider.dart';

/// 상단 AppBar (프로필 정보 포함, 뒤로가기 버튼 포함)
class AppBarWithProfile extends ConsumerWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions; // 상단바 actions 영역에 표시될 액션 버튼들
  final PreferredSizeWidget? bottom; // AppBar의 bottom 영역 (TabBar 등)
  final bool showBackButton; // 뒤로가기 버튼 표시 여부
  final VoidCallback? onBackPressed; // 뒤로가기 버튼 커스텀 동작

  const AppBarWithProfile({
    super.key,
    required this.title,
    this.actions,
    this.bottom,
    this.showBackButton = false,
    this.onBackPressed,
  });

  @override
  Size get preferredSize {
    // bottom이 있으면 높이에 포함
    if (bottom != null) {
      return Size.fromHeight(kToolbarHeight + bottom!.preferredSize.height);
    }
    return const Size.fromHeight(kToolbarHeight);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    // 뒤로가기 가능 여부 확인
    // showBackButton이 명시적으로 true로 설정된 경우 항상 표시
    // showBackButton이 false로 설정된 경우 표시 안 함
    // showBackButton이 설정되지 않은 경우 canPop에 따라 결정
    final canPop = context.canPop();
    final shouldShowBack = showBackButton == true 
        ? true 
        : (showBackButton == false ? false : canPop);

    return AppBar(
      leadingWidth: shouldShowBack ? null : 120, // 뒤로가기 버튼이 없을 때 leading 영역 넓히기
      leading: shouldShowBack
          ? IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                // onBackPressed가 있으면 항상 호출
                if (onBackPressed != null) {
                  onBackPressed!();
                } else {
                  // onBackPressed가 없으면 기본 뒤로가기 동작
                  if (context.canPop()) {
                    context.pop();
                  }
                }
              },
            )
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Text(
                'culcom',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                overflow: TextOverflow.visible,
                softWrap: false,
              ),
            ),
      title: shouldShowBack
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Text(
                'culcom',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                overflow: TextOverflow.visible,
                softWrap: false,
              ),
            )
          : null,
      centerTitle: shouldShowBack,
      automaticallyImplyLeading: false, // 기본 leading 제거
      actions: [
        // 추가 액션 버튼들 (게시글 작성 등)
        if (actions != null) ...actions!,
        // 사용자 정보 표시 (항상 고정)
        if (currentUser != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 사용자 이름
                Text(
                  currentUser.name,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(width: 8),
                // 프로필 아이콘/사진
                GestureDetector(
                  onTap: () {
                    context.go('/my');
                  },
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    backgroundImage: currentUser.profileImageUrl != null
                        ? CachedNetworkImageProvider(currentUser.profileImageUrl!)
                        : null,
                    child: currentUser.profileImageUrl == null
                        ? Icon(
                            Icons.person,
                            size: 20,
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
      ],
      bottom: bottom,
    );
  }
}

