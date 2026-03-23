// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_state_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 현재 인증 상태를 관리하는 Provider (Firestore에서 사용자 정보 포함)

@ProviderFor(authState)
final authStateProvider = AuthStateProvider._();

/// 현재 인증 상태를 관리하는 Provider (Firestore에서 사용자 정보 포함)

final class AuthStateProvider
    extends
        $FunctionalProvider<
          AsyncValue<UserModel?>,
          UserModel?,
          Stream<UserModel?>
        >
    with $FutureModifier<UserModel?>, $StreamProvider<UserModel?> {
  /// 현재 인증 상태를 관리하는 Provider (Firestore에서 사용자 정보 포함)
  AuthStateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authStateProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authStateHash();

  @$internal
  @override
  $StreamProviderElement<UserModel?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<UserModel?> create(Ref ref) {
    return authState(ref);
  }
}

String _$authStateHash() => r'71a3c3423e7622e4e4e1507d467a5df459b5ce85';

/// 현재 로그인한 사용자 (동기, Firestore에서 가져옴)

@ProviderFor(currentUser)
final currentUserProvider = CurrentUserProvider._();

/// 현재 로그인한 사용자 (동기, Firestore에서 가져옴)

final class CurrentUserProvider
    extends
        $FunctionalProvider<
          AsyncValue<UserModel?>,
          UserModel?,
          FutureOr<UserModel?>
        >
    with $FutureModifier<UserModel?>, $FutureProvider<UserModel?> {
  /// 현재 로그인한 사용자 (동기, Firestore에서 가져옴)
  CurrentUserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'currentUserProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$currentUserHash();

  @$internal
  @override
  $FutureProviderElement<UserModel?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<UserModel?> create(Ref ref) {
    return currentUser(ref);
  }
}

String _$currentUserHash() => r'9d31d678dba7b5945ea76d36bb6b4220e0369568';
