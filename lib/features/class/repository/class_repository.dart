import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'dart:io';
import '../model/class_model.dart';

/// 클래스 관련 Repository (Firestore + Storage)
class ClassRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  
  /// 클래스 컬렉션 참조
  CollectionReference get _classesCollection => _firestore.collection('classes');
  
  /// 클래스 신청 컬렉션 참조
  CollectionReference get _applicationsCollection => _firestore.collection('classApplications');

  /// 모든 클래스 가져오기 (지점별 필터링 가능)
  Future<List<ClassModel>> getClasses({String? branchId}) async {
    try {
      Query query = _classesCollection;
      
      if (branchId != null) {
        query = query.where('branchId', isEqualTo: branchId);
      }
      
      final snapshot = await query.get();
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ClassModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    } catch (e) {
      throw Exception('클래스 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 클래스 스트림 (실시간 업데이트)
  Stream<List<ClassModel>> getClassesStream({String? branchId}) {
    Query query = _classesCollection;
    
    if (branchId != null) {
      query = query.where('branchId', isEqualTo: branchId);
    }
    
    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ClassModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    });
  }

  /// 특정 클래스 가져오기
  Future<ClassModel?> getClass(String classId) async {
    try {
      final doc = await _classesCollection.doc(classId).get();
      
      if (!doc.exists) {
        return null;
      }

      final data = doc.data() as Map<String, dynamic>;
      return ClassModel.fromJson({
        ...data,
        'id': doc.id,
      });
    } catch (e) {
      throw Exception('클래스 정보를 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 리더의 클래스 목록 가져오기
  Future<List<ClassModel>> getLeaderClasses(String leaderId) async {
    try {
      final snapshot = await _classesCollection
          .where('leaderId', isEqualTo: leaderId)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ClassModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    } catch (e) {
      throw Exception('리더 클래스 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 리더의 클래스 목록 스트림 (실시간 업데이트)
  Stream<List<ClassModel>> getLeaderClassesStream(String leaderId) {
    return _classesCollection
        .where('leaderId', isEqualTo: leaderId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ClassModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    });
  }

  /// 사용자가 참여 중인 클래스 목록 가져오기
  Future<List<ClassModel>> getUserClasses(String userId) async {
    try {
      final snapshot = await _classesCollection
          .where('memberIds', arrayContains: userId)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ClassModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    } catch (e) {
      throw Exception('사용자 클래스 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자가 참여 중인 클래스 목록 스트림 (실시간 업데이트)
  Stream<List<ClassModel>> getUserClassesStream(String userId) {
    return _classesCollection
        .where('memberIds', arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ClassModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    });
  }

  /// 클래스 이미지 업로드
  Future<String> uploadClassImage(File imageFile, String classId) async {
    try {
      // 파일 존재 여부 확인
      if (!await imageFile.exists()) {
        throw Exception('이미지 파일이 존재하지 않습니다: ${imageFile.path}');
      }

      // 파일 크기 확인 (10MB 제한)
      final fileSize = await imageFile.length();
      if (fileSize > 10 * 1024 * 1024) {
        throw Exception('이미지 파일 크기가 너무 큽니다 (최대 10MB, 현재: ${(fileSize / 1024 / 1024).toStringAsFixed(2)}MB)');
      }

      debugPrint('클래스 이미지 업로드 시작: ${imageFile.path}, 크기: ${(fileSize / 1024).toStringAsFixed(2)}KB');

      final fileName = '${classId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final ref = _storage.ref().child('classes/$classId/$fileName');

      debugPrint('Storage 경로: classes/$classId/$fileName');

      // 업로드 실행
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedAt': DateTime.now().toIso8601String(),
        },
      );

      final uploadTask = ref.putFile(imageFile, metadata);
      final snapshot = await uploadTask;
      debugPrint('클래스 이미지 업로드 완료: ${snapshot.bytesTransferred} bytes');
      
      // 업로드 완료 후 다운로드 URL 가져오기
      final downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('클래스 이미지 업로드 성공: $downloadUrl');
      
      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint('Firebase Storage 오류: ${e.code} - ${e.message}');
      throw Exception('클래스 이미지 업로드 중 오류가 발생했습니다: ${e.code} - ${e.message}');
    } catch (e) {
      debugPrint('클래스 이미지 업로드 실패: $e');
      throw Exception('클래스 이미지 업로드 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 클래스 생성
  Future<ClassModel> createClass({
    required String name,
    required String branchId,
    required String leaderId,
    required String level,
    String? description,
    String? imageUrl,
    File? imageFile,
    List<ClassSchedule> schedules = const [],
  }) async {
    try {
      final docRef = _classesCollection.doc();
      final classId = docRef.id;

      // 이미지 업로드
      String? finalImageUrl = imageUrl;
      if (imageFile != null) {
        finalImageUrl = await uploadClassImage(imageFile, classId);
      }

      final classModel = ClassModel(
        id: classId,
        name: name,
        branchId: branchId,
        leaderId: leaderId,
        level: level,
        description: description,
        imageUrl: finalImageUrl,
        memberIds: [],
        schedules: schedules,
        createdAt: DateTime.now(),
      );

      await docRef.set(classModel.toJson());
      return classModel;
    } catch (e) {
      throw Exception('클래스 생성 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 클래스 업데이트
  Future<void> updateClass({
    required ClassModel classModel,
    File? newImageFile,
    bool deleteImage = false,
  }) async {
    try {
      String? finalImageUrl = classModel.imageUrl;

      // 새 이미지 업로드
      if (newImageFile != null) {
        // 기존 이미지 삭제
        if (finalImageUrl != null) {
          try {
            final ref = _storage.refFromURL(finalImageUrl);
            await ref.delete();
            debugPrint('기존 클래스 이미지 삭제 성공');
          } catch (e) {
            debugPrint('기존 클래스 이미지 삭제 실패: $e');
            // 삭제 실패해도 계속 진행
          }
        }
        finalImageUrl = await uploadClassImage(newImageFile, classModel.id);
      } else if (deleteImage) {
        // 이미지 삭제만 요청
        if (finalImageUrl != null) {
          try {
            final ref = _storage.refFromURL(finalImageUrl);
            await ref.delete();
            debugPrint('클래스 이미지 삭제 성공');
            finalImageUrl = null;
          } catch (e) {
            debugPrint('클래스 이미지 삭제 실패: $e');
          }
        }
      }

      await _classesCollection.doc(classModel.id).update({
        'name': classModel.name,
        'level': classModel.level,
        'description': classModel.description,
        'imageUrl': finalImageUrl,
        'memberIds': classModel.memberIds,
        'schedules': classModel.schedules.map((s) => s.toJson()).toList(),
      });
    } catch (e) {
      throw Exception('클래스 업데이트 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 클래스 신청
  Future<void> applyToClass({
    required String classId,
    required String userId,
  }) async {
    try {
      // 중복 신청 체크
      final existing = await _applicationsCollection
          .where('classId', isEqualTo: classId)
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .get();

      if (existing.docs.isNotEmpty) {
        throw Exception('이미 신청한 클래스입니다.');
      }

      final docRef = _applicationsCollection.doc();
      await docRef.set({
        'id': docRef.id,
        'classId': classId,
        'userId': userId,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('클래스 신청 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 클래스 신청 목록 가져오기 (리더용)
  Future<List<Map<String, dynamic>>> getClassApplications(String classId) async {
    try {
      final snapshot = await _applicationsCollection
          .where('classId', isEqualTo: classId)
          .where('status', isEqualTo: 'pending')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return <String, dynamic>{
          'applicationId': doc.id,
          ...data,
        };
      }).toList();
    } catch (e) {
      throw Exception('신청 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 클래스 신청 수락
  Future<void> acceptApplication({
    required String applicationId,
    required String classId,
    required String userId,
  }) async {
    try {
      // 신청 상태 업데이트
      await _applicationsCollection.doc(applicationId).update({
        'status': 'accepted',
      });

      // 클래스 멤버 목록에 추가
      final classDoc = await _classesCollection.doc(classId).get();
      if (classDoc.exists) {
        final data = classDoc.data() as Map<String, dynamic>;
        final memberIds = List<String>.from(data['memberIds'] ?? []);
        
        if (!memberIds.contains(userId)) {
          memberIds.add(userId);
          await _classesCollection.doc(classId).update({
            'memberIds': memberIds,
          });
        }
      }
    } catch (e) {
      throw Exception('신청 수락 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 클래스 신청 거절
  Future<void> rejectApplication(String applicationId) async {
    try {
      await _applicationsCollection.doc(applicationId).update({
        'status': 'rejected',
      });
    } catch (e) {
      throw Exception('신청 거절 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 사용자의 클래스 신청 상태 확인
  Future<String?> getUserApplicationStatus({
    required String classId,
    required String userId,
  }) async {
    try {
      final snapshot = await _applicationsCollection
          .where('classId', isEqualTo: classId)
          .where('userId', isEqualTo: userId)
          .get();

      if (snapshot.docs.isEmpty) {
        return null; // 신청하지 않음
      }

      final data = snapshot.docs.first.data() as Map<String, dynamic>;
      return data['status'] as String?; // 'pending', 'accepted', 'rejected'
    } catch (e) {
      debugPrint('신청 상태 확인 실패: $e');
      return null;
    }
  }

  /// 사용자의 모든 클래스 신청 상태 가져오기 (스트림)
  Stream<Map<String, String>> getUserApplicationsStream(String userId) {
    return _applicationsCollection
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
      final Map<String, String> result = {};
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final classId = data['classId'] as String;
        final status = data['status'] as String? ?? 'pending';
        result[classId] = status;
      }
      return result;
    });
  }
}

