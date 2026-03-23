import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../auth/repository/user_repository.dart';
import '../../auth/model/user_model.dart';

part 'user_list_provider.g.dart';

/// 사용자 목록 Provider
@riverpod
Stream<List<UserModel>> userList(Ref ref) {
  final repository = UserRepository();
  return repository.getAllUsersStream();
}

