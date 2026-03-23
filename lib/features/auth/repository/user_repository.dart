import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'dart:io';
import '../model/user_model.dart';

/// 사용자 데이터 Repository (Firestore + Storage)
class UserRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  
  /// 사용자 컬렉션 참조
  CollectionReference get _usersCollection => _firestore.collection('users');

  /// Firestore에 사용자 정보 저장
  Future<void> createUser(UserModel user) async {
    try {
      await _usersCollection.doc(user.id).set({
        'id': user.id,
        'email': user.email,
        'name': user.name,
        'branchId': user.branchId,
        'role': user.role,
        'level': user.level,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('사용자 정보 저장 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자 정보 업데이트
  Future<void> updateUser(UserModel user) async {
    try {
      await _usersCollection.doc(user.id).update({
        'name': user.name,
        'branchId': user.branchId,
        'role': user.role,
        'level': user.level,
        'profileImageUrl': user.profileImageUrl,
        'bio': user.bio,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('사용자 정보 업데이트 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자 권한 업데이트 (관리자용)
  Future<void> updateUserRole(String userId, String role) async {
    try {
      await _usersCollection.doc(userId).update({
        'role': role,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('사용자 권한 업데이트 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자 레벨 업데이트 (관리자용)
  Future<void> updateUserLevel(String userId, String level) async {
    try {
      await _usersCollection.doc(userId).update({
        'level': level,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('사용자 레벨 업데이트 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자 정보 가져오기
  Future<UserModel?> getUser(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();
      
      if (!doc.exists) {
        return null;
      }

      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) {
        return null;
      }
      
      return UserModel.fromJson({
        'id': data['id'] ?? userId,
        'email': data['email'] ?? '',
        'name': data['name'] ?? '',
        'branchId': data['branchId'],
        'role': data['role'] ?? 'member',
        'level': data['level'] ?? 'lv.1', // null이면 기본값 'lv.1'
        'profileImageUrl': data['profileImageUrl'],
        'bio': data['bio'],
      });
    } catch (e) {
      throw Exception('사용자 정보를 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자 정보 스트림 (실시간 업데이트)
  Stream<UserModel?> getUserStream(String userId) {
    return _usersCollection.doc(userId).snapshots().map((doc) {
      if (!doc.exists) {
        return null;
      }

      final data = doc.data() as Map<String, dynamic>?;
      if (data == null) {
        return null;
      }
      
      return UserModel.fromJson({
        'id': data['id'] ?? userId,
        'email': data['email'] ?? '',
        'name': data['name'] ?? '',
        'branchId': data['branchId'],
        'role': data['role'] ?? 'member',
        'level': data['level'] ?? 'lv.1', // null이면 기본값 'lv.1'
        'profileImageUrl': data['profileImageUrl'],
        'bio': data['bio'],
      });
    });
  }

  /// 지점 선택 (사용자 정보 업데이트)
  Future<void> selectBranch(String userId, String branchId) async {
    try {
      await _usersCollection.doc(userId).update({
        'branchId': branchId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('지점 선택 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 모든 사용자 목록 가져오기 (관리자용)
  Future<List<UserModel>> getAllUsers() async {
    try {
      final snapshot = await _usersCollection.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) {
          // 데이터가 null인 경우 기본값으로 생성
          return UserModel(
            id: doc.id,
            email: '',
            name: '알 수 없음',
            role: 'member',
            level: 'lv.1',
          );
        }
        
        return UserModel.fromJson({
          'id': data['id'] ?? doc.id,
          'email': data['email'] ?? '',
          'name': data['name'] ?? '',
          'branchId': data['branchId'],
          'role': data['role'] ?? 'member',
          'level': data['level'] ?? 'lv.1', // level 필드 추가
          'profileImageUrl': data['profileImageUrl'],
          'bio': data['bio'],
        });
      }).toList();
    } catch (e) {
      throw Exception('사용자 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자 목록 스트림 (실시간 업데이트, 관리자용)
  Stream<List<UserModel>> getAllUsersStream() {
    return _usersCollection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null) {
          // 데이터가 null인 경우 기본값으로 생성
          return UserModel(
            id: doc.id,
            email: '',
            name: '알 수 없음',
            role: 'member',
            level: 'lv.1',
          );
        }
        
        return UserModel.fromJson({
          'id': data['id'] ?? doc.id,
          'email': data['email'] ?? '',
          'name': data['name'] ?? '',
          'branchId': data['branchId'],
          'role': data['role'] ?? 'member',
          'level': data['level'] ?? 'lv.1', // level 필드 추가
          'profileImageUrl': data['profileImageUrl'],
          'bio': data['bio'],
        });
      }).toList();
    });
  }
  
  /// 기존 유저 데이터에 level 필드가 없는 경우 기본값으로 업데이트 (마이그레이션)
  Future<void> migrateUserLevels() async {
    try {
      final snapshot = await _usersCollection.get();
      final batch = _firestore.batch();
      int updateCount = 0;
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        // level 필드가 없거나 null인 경우 기본값 설정
        if (data['level'] == null || (data['level'] as String).isEmpty) {
          batch.update(doc.reference, {
            'level': 'lv.1',
            'updatedAt': FieldValue.serverTimestamp(),
          });
          updateCount++;
        }
      }
      
      if (updateCount > 0) {
        await batch.commit();
        debugPrint('$updateCount명의 유저 레벨 정보가 업데이트되었습니다.');
      }
    } catch (e) {
      debugPrint('유저 레벨 마이그레이션 중 오류 발생: ${e.toString()}');
      // 마이그레이션 실패해도 앱은 계속 동작하도록 예외를 던지지 않음
    }
  }

  /// 프로필 사진 업로드
  Future<String> uploadProfileImage(File imageFile, String userId) async {
    try {
      // 파일 존재 여부 확인
      if (!await imageFile.exists()) {
        throw Exception('이미지 파일이 존재하지 않습니다: ${imageFile.path}');
      }

      // 파일 크기 확인 (5MB 제한)
      final fileSize = await imageFile.length();
      if (fileSize > 5 * 1024 * 1024) {
        throw Exception('이미지 파일 크기가 너무 큽니다 (최대 5MB, 현재: ${(fileSize / 1024 / 1024).toStringAsFixed(2)}MB)');
      }

      debugPrint('프로필 이미지 업로드 시작: ${imageFile.path}, 크기: ${(fileSize / 1024).toStringAsFixed(2)}KB');

      final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('profiles/$userId/$fileName');

      debugPrint('Storage 경로: profiles/$userId/$fileName');

      // 업로드 실행
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': userId,
          'uploadedAt': DateTime.now().toIso8601String(),
        },
      );

      final uploadTask = ref.putFile(imageFile, metadata);
      final snapshot = await uploadTask;
      debugPrint('프로필 이미지 업로드 완료: ${snapshot.bytesTransferred} bytes');
      
      // 업로드 완료 후 다운로드 URL 가져오기
      final downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('프로필 이미지 업로드 성공: $downloadUrl');
      
      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint('Firebase Storage 오류: ${e.code} - ${e.message}');
      throw Exception('프로필 이미지 업로드 중 오류가 발생했습니다: ${e.code} - ${e.message}');
    } catch (e) {
      debugPrint('프로필 이미지 업로드 실패: $e');
      throw Exception('프로필 이미지 업로드 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 프로필 업데이트 (프로필 사진, 자기 소개)
  Future<void> updateProfile({
    required String userId,
    String? profileImageUrl,
    String? bio,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (profileImageUrl != null) {
        updateData['profileImageUrl'] = profileImageUrl;
      }

      if (bio != null) {
        updateData['bio'] = bio;
      }

      await _usersCollection.doc(userId).update(updateData);
      debugPrint('프로필 업데이트 완료: $userId');
    } catch (e) {
      debugPrint('프로필 업데이트 실패: $e');
      throw Exception('프로필 업데이트 중 오류가 발생했습니다: ${e.toString()}');
    }
  }
}

