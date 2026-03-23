import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../branch/repository/branch_repository.dart';
import '../../branch/model/branch_model.dart';

part 'branch_list_provider.g.dart';

/// 지점 목록 Provider
@riverpod
Future<List<BranchModel>> branchList(Ref ref) async {
  final repository = BranchRepository();
  return await repository.getAllBranches();
}

