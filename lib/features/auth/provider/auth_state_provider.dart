import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../model/user_model.dart';
import '../repository/auth_repository.dart';
import '../repository/user_repository.dart';

part 'auth_state_provider.g.dart';

/// 현재 인증 상태를 관리하는 Provider (Firestore에서 사용자 정보 포함)
@riverpod
Stream<UserModel?> authState(Ref ref) {
  final authRepository = AuthRepository();
  final userRepository = UserRepository();
  
  return authRepository.authStateChanges.asyncMap((firebaseUser) async {
    if (firebaseUser == null) {
      return null;
    }
    
    // Firestore에서 사용자 정보 가져오기
    final user = await userRepository.getUser(firebaseUser.uid);
    if (user != null) {
      return user;
    }
    
    // Firestore에 없으면 기본값으로 생성
    return UserModel(
      id: firebaseUser.uid,
      email: firebaseUser.email ?? '',
      name: firebaseUser.displayName ?? firebaseUser.email?.split('@')[0] ?? '사용자',
      branchId: null,
      role: 'member',
      level: 'lv.1',
    );
  });
}

/// 현재 로그인한 사용자 (동기, Firestore에서 가져옴)
@riverpod
Future<UserModel?> currentUser(Ref ref) async {
  final authRepository = AuthRepository();
  final userRepository = UserRepository();
  final firebaseUser = authRepository.currentUser;
  
  if (firebaseUser == null) {
    return null;
  }
  
  // Firestore에서 사용자 정보 가져오기
  final user = await userRepository.getUser(firebaseUser.uid);
  if (user != null) {
    return user;
  }
  
  // Firestore에 없으면 기본값
  return UserModel(
    id: firebaseUser.uid,
    email: firebaseUser.email ?? '',
    name: firebaseUser.displayName ?? firebaseUser.email?.split('@')[0] ?? '사용자',
    branchId: null,
    role: 'member',
    level: 'lv.1', // level 필드 추가
  );
}

