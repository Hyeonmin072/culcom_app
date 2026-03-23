import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// 뒤로가기 버튼 처리 위젯 (Android/iOS 공통)
class BackButtonHandler extends StatelessWidget {
  final Widget child;
  final VoidCallback? onBackPressed;

  const BackButtonHandler({
    super.key,
    required this.child,
    this.onBackPressed,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // 항상 false로 설정하고 onPopInvoked에서 처리
      onPopInvoked: (didPop) async {
        if (didPop) return;
        
        // onBackPressed가 있으면 호출, 없으면 기본 뒤로가기
        if (onBackPressed != null) {
          onBackPressed!();
        } else {
          if (context.canPop()) {
            context.pop();
          }
        }
      },
      child: child,
    );
  }
}

