import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'common/router/app_router.dart';
import 'common/styles/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Firebase 초기화
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Riverpod을 사용하기 위해 ProviderScope로 감쌉니다.
  runApp(const ProviderScope(child: ColcumApp()));
}

/// ColcumApp 메인 위젯
class ColcumApp extends StatelessWidget {
  const ColcumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Colcum App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light, // 항상 라이트 테마만 사용
      routerConfig: AppRouter.router,
    );
  }
}