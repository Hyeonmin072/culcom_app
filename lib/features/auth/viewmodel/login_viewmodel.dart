import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../model/user_model.dart';
import '../repository/auth_repository.dart';

part 'login_viewmodel.g.dart';

/// 로그인 ViewModel
@riverpod
class LoginViewModel extends _$LoginViewModel {
  late final AuthRepository _repository;

  @override
  AsyncValue<UserModel?> build() {
    _repository = AuthRepository();
    return const AsyncValue.data(null);
  }

  /// 로그인 처리
  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();

    try {
      final user = await _repository.login(
        email: email,
        password: password,
      );
      state = AsyncValue.data(user);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  /// Google 로그인 처리
  Future<void> signInWithGoogle() async {
    state = const AsyncValue.loading();

    try {
      final user = await _repository.signInWithGoogle();
      state = AsyncValue.data(user);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  /// 로그아웃 처리
  Future<void> logout() async {
    // ref.mounted 확인 후 상태 업데이트
    if (!ref.mounted) return;
    
    try {
      // 로그아웃 실행
      await _repository.logout();
      
      // ref.mounted 다시 확인 후 상태 업데이트
      if (ref.mounted) {
        state = const AsyncValue.data(null);
      }
    } catch (e, _) {
      // 에러가 발생해도 로그아웃 상태로 변경 (mounted 확인)
      if (ref.mounted) {
        state = const AsyncValue.data(null);
      }
      // 에러는 로그만 남기고 rethrow하지 않음
    }
  }
}

