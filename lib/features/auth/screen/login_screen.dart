import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../common/widgets/back_button_handler.dart';
import '../viewmodel/login_viewmodel.dart';
import '../model/user_model.dart';

/// 로그인 화면
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// 로그인 버튼 클릭 처리
  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      final viewModel = ref.read(loginViewModelProvider.notifier);
      await viewModel.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      
      // 로그인 성공 시 홈으로 이동
      if (mounted) {
        final loginState = ref.read(loginViewModelProvider);
        if (loginState.hasError) {
          // 에러가 있으면 표시 (이미 UI에서 표시됨)
          return;
        }
        
        if (loginState.hasValue && loginState.value != null) {
          context.go('/home');
        }
      }
    } catch (e) {
      // 에러는 이미 viewModel에서 처리되므로 여기서는 추가 처리 불필요
      debugPrint('로그인 에러: $e');
    }
  }

  /// Google 로그인 버튼 클릭 처리
  Future<void> _handleGoogleLogin() async {
    try {
      final viewModel = ref.read(loginViewModelProvider.notifier);
      await viewModel.signInWithGoogle();
      // 로그인 성공 시 화면 이동은 ref.listen에서 자동으로 처리됨
    } catch (e) {
      // 에러는 이미 viewModel에서 처리되므로 여기서는 추가 처리 불필요
      debugPrint('Google 로그인 에러: $e');
    }
  }


  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(loginViewModelProvider);

    // 로그인 성공 시 자동으로 화면 이동 (Google 로그인용)
    ref.listen<AsyncValue<UserModel?>>(
      loginViewModelProvider,
      (previous, next) {
        if (next.hasValue && next.value != null && mounted) {
          final user = next.value!;
          
          // 지점이 없으면 지점 선택 화면으로 이동
          if (user.branchId == null || user.branchId!.isEmpty) {
            context.go('/branch-select');
          } else {
            // 지점이 있으면 홈으로 이동
            context.go('/home');
          }
        }
      },
    );

    return BackButtonHandler(
      onBackPressed: () {
        // 로그인 화면에서는 뒤로가기 동작하지 않음 (앱 종료 방지)
        // 아무것도 하지 않음
      },
      child: Scaffold(
        body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 60),
                // 로고 영역
                _buildLogo(),
                const SizedBox(height: 60),
                // 이메일 입력 필드
                _buildEmailField(),
                const SizedBox(height: 16),
                // 비밀번호 입력 필드
                _buildPasswordField(),
                const SizedBox(height: 8),
                // 비밀번호 찾기 (선택적)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      // TODO: 비밀번호 찾기 기능 구현
                    },
                    child: const Text('비밀번호 찾기'),
                  ),
                ),
                const SizedBox(height: 24),
                // 로그인 버튼
                _buildLoginButton(loginState.isLoading),
                const SizedBox(height: 24),
                // 구분선
                _buildDivider(),
                const SizedBox(height: 24),
                // Google 로그인 버튼
                _buildGoogleLoginButton(loginState.isLoading),
                const SizedBox(height: 16),
                // 회원가입 링크
                _buildSignUpLink(),
                // 에러 메시지 표시
                if (loginState.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      loginState.error.toString().replaceAll('Exception: ', ''),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  /// 로고 영역
  Widget _buildLogo() {
    return Column(
      children: [
        // 로고 아이콘 (고양이 아이콘으로 대체, 실제로는 이미지 사용)
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.pets,
            size: 60,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 24),
        // 앱 이름
        Text(
          'culcom',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        const SizedBox(height: 8),
        Text(
          '언어 교환 스터디 모임',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  /// 이메일 입력 필드
  Widget _buildEmailField() {
    return TextFormField(
      controller: _emailController,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      decoration: const InputDecoration(
        labelText: '이메일',
        hintText: '이메일을 입력하세요',
        prefixIcon: Icon(Icons.email_outlined),
        border: OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '이메일을 입력해주세요';
        }
        if (!value.contains('@')) {
          return '올바른 이메일 형식이 아닙니다';
        }
        return null;
      },
    );
  }

  /// 비밀번호 입력 필드
  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _handleLogin(),
      decoration: InputDecoration(
        labelText: '비밀번호',
        hintText: '비밀번호를 입력하세요',
        prefixIcon: const Icon(Icons.lock_outlined),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '비밀번호를 입력해주세요';
        }
        if (value.length < 6) {
          return '비밀번호는 6자 이상이어야 합니다';
        }
        return null;
      },
    );
  }

  /// 로그인 버튼
  Widget _buildLoginButton(bool isLoading) {
    return FilledButton(
      onPressed: isLoading ? null : _handleLogin,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: isLoading
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : const Text(
              '로그인',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }

  /// 구분선 (또는 텍스트)
  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(
          child: Divider(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            '또는',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Divider(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ],
    );
  }

  /// Google 로그인 버튼
  Widget _buildGoogleLoginButton(bool isLoading) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : _handleGoogleLogin,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        side: BorderSide(
          color: Theme.of(context).colorScheme.outline,
        ),
      ),
      icon: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: const Center(
                child: Text(
                  'G',
                  style: TextStyle(
                    color: Color(0xFF4285F4),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
      label: const Text(
        'Google로 로그인',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// 회원가입 링크
  Widget _buildSignUpLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '계정이 없으신가요? ',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        TextButton(
          onPressed: () {
            context.go('/signup');
          },
          child: const Text('회원가입'),
        ),
      ],
    );
  }
}

