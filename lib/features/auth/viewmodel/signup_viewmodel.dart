import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../model/user_model.dart';
import '../repository/auth_repository.dart';

part 'signup_viewmodel.g.dart';

/// 회원가입 ViewModel
@riverpod
class SignUpViewModel extends _$SignUpViewModel {
  late final AuthRepository _repository;

  @override
  AsyncValue<UserModel?> build() {
    _repository = AuthRepository();
    return const AsyncValue.data(null);
  }

  /// 회원가입 처리
  Future<void> signUp({
    required String email,
    required String password,
    required String name,
    String? branchId, // 지점 ID 추가
  }) async {
    state = const AsyncValue.loading();

    try {
      final user = await _repository.signUp(
        email: email,
        password: password,
        name: name,
        branchId: branchId,
      );
      state = AsyncValue.data(user);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }
}

