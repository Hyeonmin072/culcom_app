import 'package:cloud_firestore/cloud_firestore.dart';

/// 첫 관리자 설정 스크립트
/// 사용법: dart run scripts/set_admin.dart <사용자ID>
void main(List<String> args) async {
  if (args.isEmpty) {
    print('사용법: dart run scripts/set_admin.dart <사용자ID>');
    print('예시: dart run scripts/set_admin.dart EC1BaTjfmbRLBjDhQ2SngSHrd3v2');
    return;
  }

  final userId = args[0];
  final firestore = FirebaseFirestore.instance;

  try {
    await firestore.collection('users').doc(userId).update({
      'role': 'admin',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    print('✅ 사용자 $userId를 관리자로 설정했습니다.');
  } catch (e) {
    print('❌ 오류 발생: $e');
  }
}

