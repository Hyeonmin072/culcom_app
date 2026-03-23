// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'branch_list_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// 지점 목록 Provider

@ProviderFor(branchList)
final branchListProvider = BranchListProvider._();

/// 지점 목록 Provider

final class BranchListProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<BranchModel>>,
          List<BranchModel>,
          FutureOr<List<BranchModel>>
        >
    with
        $FutureModifier<List<BranchModel>>,
        $FutureProvider<List<BranchModel>> {
  /// 지점 목록 Provider
  BranchListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'branchListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$branchListHash();

  @$internal
  @override
  $FutureProviderElement<List<BranchModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<BranchModel>> create(Ref ref) {
    return branchList(ref);
  }
}

String _$branchListHash() => r'f9239414fe5374bf72b33cd369e3fcc811de2766';
