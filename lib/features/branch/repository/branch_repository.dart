import 'package:cloud_firestore/cloud_firestore.dart';
import '../model/branch_model.dart';

/// 지점 관련 Repository (Firestore)
class BranchRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 지점 컬렉션 참조
  CollectionReference get _branchesCollection => _firestore.collection('branches');

  /// 모든 지점 목록 가져오기
  Future<List<BranchModel>> getAllBranches() async {
    try {
      final snapshot = await _branchesCollection.get();
      final branches = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return BranchModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
      
      // 디버그: 지점 목록 개수 확인
      print('지점 목록 개수: ${branches.length}');
      
      return branches;
    } catch (e, stackTrace) {
      print('지점 목록 가져오기 오류: $e');
      print('스택 트레이스: $stackTrace');
      throw Exception('지점 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 지점 스트림 (실시간 업데이트)
  Stream<List<BranchModel>> getAllBranchesStream() {
    return _branchesCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return BranchModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    });
  }

  /// 특정 지점 가져오기
  Future<BranchModel?> getBranch(String branchId) async {
    try {
      if (branchId.isEmpty) {
        return null;
      }
      
      final doc = await _branchesCollection.doc(branchId).get();
      
      if (!doc.exists) {
        return null;
      }

      final data = doc.data();
      if (data == null) {
        return null;
      }

      return BranchModel.fromJson({
        ...(data as Map<String, dynamic>),
        'id': doc.id,
      });
    } catch (e) {
      throw Exception('지점 정보를 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 새 지점 생성
  Future<BranchModel> createBranch({
    required String name,
    required String address,
  }) async {
    try {
      final docRef = _branchesCollection.doc();
      final branch = BranchModel(
        id: docRef.id,
        name: name,
        address: address,
        createdAt: DateTime.now(),
      );
      await docRef.set(branch.toJson());
      return branch;
    } catch (e) {
      throw Exception('지점 생성 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 지점 정보 업데이트
  Future<void> updateBranch({
    required String branchId,
    required String name,
    required String address,
  }) async {
    try {
      await _branchesCollection.doc(branchId).update({
        'name': name,
        'address': address,
      });
    } catch (e) {
      throw Exception('지점 정보 업데이트 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 지점 삭제
  Future<void> deleteBranch(String branchId) async {
    try {
      await _branchesCollection.doc(branchId).delete();
    } catch (e) {
      throw Exception('지점 삭제 중 오류가 발생했습니다: ${e.toString()}');
    }
  }
}

