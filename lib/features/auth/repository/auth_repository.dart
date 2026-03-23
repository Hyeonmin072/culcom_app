import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import '../model/user_model.dart';
import 'user_repository.dart';

/// 인증 관련 Repository (Firebase Auth)
class AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final UserRepository _userRepository = UserRepository();
  
  // Web 플랫폼일 경우 Client ID를 명시적으로 설정
  // Firebase Console → 프로젝트 설정 → 일반 → Web 앱에서 OAuth 2.0 Client ID 확인
  // 형식: 숫자-문자열.apps.googleusercontent.com
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: kIsWeb 
        ? '265390007192-ubrc1t0cvsifdnk85785g287rrpvk5cm.apps.googleusercontent.com'
        : null, // Android/iOS는 자동으로 처리됨
  );

  /// 현재 로그인한 사용자 가져오기
  User? get currentUser => _auth.currentUser;

  /// 현재 사용자 스트림
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// 이메일/비밀번호 로그인
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('로그인에 실패했습니다.');
      }

      return _userModelFromFirebaseUser(user);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('로그인 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 이메일/비밀번호 회원가입
  Future<UserModel> signUp({
    required String email,
    required String password,
    required String name,
    String? branchId, // 지점 ID 추가
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('회원가입에 실패했습니다.');
      }

      // 사용자 프로필 업데이트 (이름)
      await user.updateDisplayName(name);
      await user.reload();
      final updatedUser = _auth.currentUser;

      if (updatedUser == null) {
        throw Exception('사용자 정보를 불러올 수 없습니다.');
      }

      // Firestore에 사용자 정보 저장
      final userModel = _userModelFromFirebaseUser(updatedUser).copyWith(branchId: branchId);
      await _userRepository.createUser(userModel);

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('회원가입 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// Google 로그인
  Future<UserModel> signInWithGoogle() async {
    try {
      // Google 로그인 플로우 시작
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        throw Exception('Google 로그인이 취소되었습니다.');
      }

      // Google 인증 정보 가져오기
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // Firebase 인증 크리덴셜 생성
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Firebase에 로그인
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user == null) {
        throw Exception('Google 로그인에 실패했습니다.');
      }

      // Firestore에서 사용자 정보 가져오기
      final existingUser = await _userRepository.getUser(user.uid);
      
      if (existingUser == null) {
        // 첫 로그인인 경우 Firestore에 사용자 정보 저장 (지점 없이)
        final userModel = _userModelFromFirebaseUser(user);
        await _userRepository.createUser(userModel);
        return userModel;
      }

      // 기존 사용자는 Firestore의 정보 반환 (지점 포함)
      return existingUser;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('Google 로그인 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 로그아웃
  Future<void> logout() async {
    try {
      // Google 로그인도 함께 로그아웃 (에러가 발생해도 계속 진행)
      try {
        await _googleSignIn.signOut();
      } catch (e) {
        // Google Sign-In 로그아웃 실패는 무시 (이미 로그아웃되었거나 Google 로그인을 사용하지 않은 경우)
        debugPrint('Google Sign-In 로그아웃 실패 (무시): $e');
      }
      
      // Firebase Auth 로그아웃
      await _auth.signOut();
    } catch (e) {
      // Firebase Auth 로그아웃 실패도 처리
      debugPrint('Firebase Auth 로그아웃 실패: $e');
      // 이미 로그아웃된 상태일 수 있으므로 에러를 던지지 않음
      // throw Exception('로그아웃 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 비밀번호 재설정 이메일 전송
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw Exception('비밀번호 재설정 이메일 전송 중 오류가 발생했습니다.');
    }
  }

  /// Firebase User를 UserModel로 변환
  UserModel _userModelFromFirebaseUser(User user) {
    return UserModel(
      id: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? user.email?.split('@')[0] ?? '사용자',
      branchId: null, // Firestore에서 가져올 예정
    );
  }

  /// Firebase Auth 예외를 사용자 친화적 메시지로 변환
  Exception _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return Exception('비밀번호가 너무 약합니다.');
      case 'email-already-in-use':
        return Exception('이미 사용 중인 이메일입니다.');
      case 'user-not-found':
        return Exception('등록되지 않은 이메일입니다.');
      case 'wrong-password':
        return Exception('비밀번호가 올바르지 않습니다.');
      case 'invalid-email':
        return Exception('올바른 이메일 형식이 아닙니다.');
      case 'user-disabled':
        return Exception('비활성화된 계정입니다.');
      case 'too-many-requests':
        return Exception('너무 많은 요청이 발생했습니다. 잠시 후 다시 시도해주세요.');
      case 'operation-not-allowed':
        return Exception('허용되지 않은 작업입니다.');
      case 'network-request-failed':
        return Exception('네트워크 연결을 확인해주세요.');
      default:
        return Exception(e.message ?? '인증 중 오류가 발생했습니다.');
    }
  }
}

