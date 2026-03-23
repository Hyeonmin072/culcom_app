import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../viewmodel/signup_viewmodel.dart';
import '../provider/branch_list_provider.dart';
import '../../branch/model/branch_model.dart';
import '../../../common/widgets/back_button_handler.dart';

/// 회원가입 화면
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _selectedBranchId;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  /// 회원가입 버튼 클릭 처리
  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedBranchId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('지점을 선택해주세요')),
      );
      return;
    }

    final viewModel = ref.read(signUpViewModelProvider.notifier);
    await viewModel.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      name: _nameController.text.trim(),
      branchId: _selectedBranchId,
    );

    // 회원가입 성공 시 홈으로 이동
    _navigateToHomeIfSignedUp();
  }

  /// 회원가입 성공 시 홈으로 이동
  void _navigateToHomeIfSignedUp() {
    if (mounted) {
      final signUpState = ref.read(signUpViewModelProvider);
      if (signUpState.hasValue && signUpState.value != null) {
        context.go('/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final signUpState = ref.watch(signUpViewModelProvider);

    final branchesAsync = ref.watch(branchListProvider);

    return BackButtonHandler(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('회원가입'),
        ),
        body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                // 안내 문구
                Text(
                  'culcom에 오신 것을 환영합니다!',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  '언어 교환 스터디 모임에 참여하세요',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // 이름 입력 필드
                _buildNameField(),
                const SizedBox(height: 16),
                // 이메일 입력 필드
                _buildEmailField(),
                const SizedBox(height: 16),
                // 비밀번호 입력 필드
                _buildPasswordField(),
                const SizedBox(height: 16),
                // 비밀번호 확인 입력 필드
                _buildConfirmPasswordField(),
                const SizedBox(height: 16),
                // 지점 선택 필드
                _buildBranchField(branchesAsync),
                const SizedBox(height: 24),
                // 회원가입 버튼
                _buildSignUpButton(signUpState.isLoading),
                const SizedBox(height: 16),
                // 로그인 링크
                _buildLoginLink(),
                // 에러 메시지 표시
                if (signUpState.hasError)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      signUpState.error.toString().replaceAll('Exception: ', ''),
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

  /// 지점 선택 필드
  Widget _buildBranchField(AsyncValue<List<BranchModel>> branchesAsync) {
    return branchesAsync.when(
      data: (branches) {
        return DropdownButtonFormField<String>(
          value: _selectedBranchId,
          decoration: const InputDecoration(
            labelText: '지점 선택',
            hintText: '지점을 선택하세요',
            prefixIcon: Icon(Icons.location_on),
            border: OutlineInputBorder(),
          ),
          items: branches.map((branch) {
            return DropdownMenuItem<String>(
              value: branch.id,
              child: Text('${branch.name} (${branch.address})'),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedBranchId = value;
            });
          },
          validator: (value) {
            if (value == null || value.isEmpty) {
              return '지점을 선택해주세요';
            }
            return null;
          },
        );
      },
      loading: () => DropdownButtonFormField<String>(
        decoration: const InputDecoration(
          labelText: '지점 선택',
          prefixIcon: Icon(Icons.location_on),
          border: OutlineInputBorder(),
        ),
        items: const [],
        hint: const Text('지점 목록을 불러오는 중...'),
        onChanged: (value) {},
      ),
      error: (error, stack) {
        // 에러 상세 정보 표시
        final errorMessage = error.toString().replaceAll('Exception: ', '');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              decoration: InputDecoration(
                labelText: '지점 선택',
                prefixIcon: const Icon(Icons.location_on),
                border: const OutlineInputBorder(),
                errorText: '지점 목록을 불러올 수 없습니다',
              ),
              readOnly: true,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '오류: $errorMessage',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 이름 입력 필드
  Widget _buildNameField() {
    return TextFormField(
      controller: _nameController,
      textInputAction: TextInputAction.next,
      decoration: const InputDecoration(
        labelText: '이름',
        hintText: '이름을 입력하세요',
        prefixIcon: Icon(Icons.person_outlined),
        border: OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '이름을 입력해주세요';
        }
        if (value.length < 2) {
          return '이름은 2자 이상이어야 합니다';
        }
        return null;
      },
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
      textInputAction: TextInputAction.next,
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

  /// 비밀번호 확인 입력 필드
  Widget _buildConfirmPasswordField() {
    return TextFormField(
      controller: _confirmPasswordController,
      obscureText: _obscureConfirmPassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _handleSignUp(),
      decoration: InputDecoration(
        labelText: '비밀번호 확인',
        hintText: '비밀번호를 다시 입력하세요',
        prefixIcon: const Icon(Icons.lock_outlined),
        suffixIcon: IconButton(
          icon: Icon(
            _obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () {
            setState(() {
              _obscureConfirmPassword = !_obscureConfirmPassword;
            });
          },
        ),
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return '비밀번호 확인을 입력해주세요';
        }
        if (value != _passwordController.text) {
          return '비밀번호가 일치하지 않습니다';
        }
        return null;
      },
    );
  }

  /// 회원가입 버튼
  Widget _buildSignUpButton(bool isLoading) {
    return FilledButton(
      onPressed: isLoading ? null : _handleSignUp,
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
              '회원가입',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
    );
  }

  /// 로그인 링크
  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '이미 계정이 있으신가요? ',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        TextButton(
          onPressed: () {
            context.go('/login');
          },
          child: const Text('로그인'),
        ),
      ],
    );
  }
}

