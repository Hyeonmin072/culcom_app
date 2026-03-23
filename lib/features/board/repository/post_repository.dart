import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'dart:io';
import '../model/post_model.dart';

/// 게시글 관련 Repository (Firestore + Storage)
class PostRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// 게시글 컬렉션 참조
  CollectionReference get _postsCollection => _firestore.collection('posts');

  /// 이미지 업로드
  Future<String> uploadImage(File imageFile, String postId, int index) async {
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

      debugPrint('이미지 업로드 시작: ${imageFile.path}, 크기: ${(fileSize / 1024).toStringAsFixed(2)}KB');

      final fileName = '${postId}_${DateTime.now().millisecondsSinceEpoch}_$index.jpg';
      final ref = _storage.ref().child('posts/$postId/$fileName');

      debugPrint('Storage 경로: posts/$postId/$fileName');

      // 업로드 실행 (메타데이터 추가)
      final metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': postId,
          'uploadedAt': DateTime.now().toIso8601String(),
        },
      );

      final uploadTask = ref.putFile(imageFile, metadata);
      
      // 업로드 진행률 모니터링
      uploadTask.snapshotEvents.listen((taskSnapshot) {
        if (taskSnapshot.totalBytes > 0) {
          final progress = (taskSnapshot.bytesTransferred / taskSnapshot.totalBytes) * 100;
          debugPrint('업로드 진행률: ${progress.toStringAsFixed(1)}%');
        }
      });
      
      final snapshot = await uploadTask;
      debugPrint('업로드 완료: ${snapshot.bytesTransferred} bytes');
      
      // 업로드 완료 후 다운로드 URL 가져오기
      final downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint('이미지 업로드 성공: $downloadUrl');
      
      return downloadUrl;
    } on FirebaseException catch (e) {
      debugPrint('Firebase Storage 오류: ${e.code} - ${e.message}');
      debugPrint('오류 상세: ${e.toString()}');
      
      String errorMessage = '이미지 업로드 중 오류가 발생했습니다';
      switch (e.code) {
        case 'object-not-found':
          errorMessage = 'Storage 경로를 찾을 수 없습니다. Firebase Storage가 활성화되어 있는지 확인해주세요.';
          break;
        case 'unauthorized':
          errorMessage = '업로드 권한이 없습니다. Storage 보안 규칙을 확인해주세요.';
          break;
        case 'quota-exceeded':
          errorMessage = 'Storage 용량이 초과되었습니다.';
          break;
        case 'unauthenticated':
          errorMessage = '인증이 필요합니다. 로그인 상태를 확인해주세요.';
          break;
        default:
          errorMessage = '이미지 업로드 중 오류가 발생했습니다: ${e.code} - ${e.message}';
      }
      
      throw Exception(errorMessage);
    } catch (e, stackTrace) {
      debugPrint('이미지 업로드 실패: $e');
      debugPrint('스택 트레이스: $stackTrace');
      throw Exception('이미지 업로드 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 여러 이미지 업로드
  Future<List<String>> uploadImages(
    List<File> imageFiles,
    String postId,
  ) async {
    try {
      final List<String> urls = [];
      for (int i = 0; i < imageFiles.length; i++) {
        final url = await uploadImage(imageFiles[i], postId, i);
        urls.add(url);
      }
      return urls;
    } catch (e) {
      debugPrint('이미지 업로드 실패: $e');
      throw Exception('이미지 업로드 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글 생성
  Future<PostModel> createPost({
    required String title,
    required String content,
    required String authorId,
    String? authorName,
    required bool isAnonymous,
    required String type,
    String? branchId,
    String? classId,
    String? level,
    List<File>? imageFiles,
  }) async {
    final now = DateTime.now();
    final postRef = _postsCollection.doc();
    final postId = postRef.id;

    List<String> imageUrls = [];
    
    try {
      // 이미지 업로드 (게시글 생성 전에 먼저 업로드)
      if (imageFiles != null && imageFiles.isNotEmpty) {
        debugPrint('이미지 업로드 시작: ${imageFiles.length}개');
        imageUrls = await uploadImages(imageFiles, postId);
        debugPrint('이미지 업로드 완료: ${imageUrls.length}개');
      }

      final postData = {
        'id': postId,
        'title': title,
        'content': content,
        'authorId': authorId,
        'authorName': isAnonymous ? null : authorName,
        'isAnonymous': isAnonymous,
        'type': type,
        'branchId': branchId,
        'classId': classId,
        'level': level,
        'imageUrls': imageUrls,
        'likedBy': [],
        'dislikedBy': [],
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      };

      await postRef.set(postData);
      debugPrint('게시글 생성 완료: $postId');

      return PostModel.fromJson({
        ...postData,
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });
    } catch (e) {
      debugPrint('게시글 생성 실패: $e');
      
      // 이미지 업로드는 성공했지만 게시글 생성이 실패한 경우, 업로드된 이미지 삭제 (선택사항)
      // Storage 비용을 절약하기 위해 주석 처리 (필요시 활성화)
      // if (imageUrls.isNotEmpty) {
      //   try {
      //     for (final url in imageUrls) {
      //       await _storage.refFromURL(url).delete();
      //     }
      //   } catch (deleteError) {
      //     debugPrint('업로드된 이미지 삭제 실패: $deleteError');
      //   }
      // }
      
      throw Exception('게시글 작성 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글 목록 가져오기 (타입별 필터링)
  Future<List<PostModel>> getPosts({
    String? type,
    String? branchId,
    String? classId,
    String? level,
  }) async {
    try {
      Query query = _postsCollection;

      // where 절을 먼저 적용
      if (type != null) {
        query = query.where('type', isEqualTo: type);
      }
      if (branchId != null) {
        query = query.where('branchId', isEqualTo: branchId);
      }
      if (classId != null) {
        query = query.where('classId', isEqualTo: classId);
      }
      if (level != null) {
        query = query.where('level', isEqualTo: level);
      }

      // orderBy는 마지막에 적용 (단일 필드 정렬만 사용)
      query = query.orderBy('createdAt', descending: true);

      final snapshot = await query.get();
      final posts = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return PostModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
      
      // 클라이언트 측에서 날짜순 정렬 (이중 정렬 보장)
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return posts;
    } catch (e) {
      debugPrint('게시글 목록 가져오기 실패: $e');
      throw Exception('게시글 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글 스트림 (실시간 업데이트)
  Stream<List<PostModel>> getPostsStream({
    String? type,
    String? branchId,
    String? classId,
    String? level,
  }) {
    Query query = _postsCollection;

    // where 절을 먼저 적용
    if (type != null) {
      query = query.where('type', isEqualTo: type);
    }
    if (branchId != null) {
      query = query.where('branchId', isEqualTo: branchId);
    }
    if (classId != null) {
      query = query.where('classId', isEqualTo: classId);
    }
    if (level != null) {
      query = query.where('level', isEqualTo: level);
    }

    // orderBy는 마지막에 적용
    query = query.orderBy('createdAt', descending: true);

    return query.snapshots().map((snapshot) {
      final posts = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return PostModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
      
      // 클라이언트 측에서 날짜순 정렬 (이중 정렬 보장)
      posts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      
      return posts;
    });
  }

  /// 특정 게시글 가져오기
  Future<PostModel?> getPost(String postId) async {
    try {
      final doc = await _postsCollection.doc(postId).get();
      if (!doc.exists) {
        return null;
      }
      final data = doc.data() as Map<String, dynamic>;
      return PostModel.fromJson({
        ...data,
        'id': doc.id,
      });
    } catch (e) {
      debugPrint('게시글 가져오기 실패: $e');
      throw Exception('게시글을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글 삭제
  Future<void> deletePost(String postId) async {
    try {
      await _postsCollection.doc(postId).delete();
    } catch (e) {
      debugPrint('게시글 삭제 실패: $e');
      throw Exception('게시글 삭제 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글 수정
  Future<void> updatePost({
    required String postId,
    required String title,
    required String content,
    required bool isAnonymous,
    List<File>? newImageFiles,
    List<String>? existingImageUrls,
    List<String>? imagesToDelete,
  }) async {
    try {
      final postRef = _postsCollection.doc(postId);
      final postDoc = await postRef.get();
      
      if (!postDoc.exists) {
        throw Exception('게시글을 찾을 수 없습니다');
      }

      final now = DateTime.now();
      List<String> finalImageUrls = List.from(existingImageUrls ?? []);

      // 새 이미지 업로드
      if (newImageFiles != null && newImageFiles.isNotEmpty) {
        final newUrls = await uploadImages(newImageFiles, postId);
        finalImageUrls.addAll(newUrls);
      }

      // 삭제할 이미지 처리
      if (imagesToDelete != null && imagesToDelete.isNotEmpty) {
        for (final url in imagesToDelete) {
          try {
            final ref = _storage.refFromURL(url);
            await ref.delete();
            debugPrint('이미지 삭제 성공: $url');
          } catch (e) {
            debugPrint('이미지 삭제 실패: $url - $e');
            // 삭제 실패해도 계속 진행
          }
        }
      }

      // 게시글 업데이트
      await postRef.update({
        'title': title,
        'content': content,
        'isAnonymous': isAnonymous,
        'authorName': isAnonymous ? null : (postDoc.data() as Map<String, dynamic>)['authorName'],
        'imageUrls': finalImageUrls,
        'updatedAt': Timestamp.fromDate(now),
      });

      debugPrint('게시글 수정 완료: $postId');
    } catch (e) {
      debugPrint('게시글 수정 실패: $e');
      throw Exception('게시글 수정 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글 추천/비추천 토글
  Future<void> toggleLike(String postId, String userId, bool isLike) async {
    try {
      final postRef = _postsCollection.doc(postId);
      final postDoc = await postRef.get();
      
      if (!postDoc.exists) {
        throw Exception('게시글을 찾을 수 없습니다');
      }

      final data = postDoc.data() as Map<String, dynamic>;
      final likedBy = List<String>.from(data['likedBy'] ?? []);
      final dislikedBy = List<String>.from(data['dislikedBy'] ?? []);

      if (isLike) {
        // 추천
        if (likedBy.contains(userId)) {
          // 이미 추천했으면 취소
          likedBy.remove(userId);
        } else {
          // 추천 추가
          likedBy.add(userId);
          // 비추천에서 제거 (추천과 비추천은 동시에 불가능)
          dislikedBy.remove(userId);
        }
      } else {
        // 비추천
        if (dislikedBy.contains(userId)) {
          // 이미 비추천했으면 취소
          dislikedBy.remove(userId);
        } else {
          // 비추천 추가
          dislikedBy.add(userId);
          // 추천에서 제거
          likedBy.remove(userId);
        }
      }

      await postRef.update({
        'likedBy': likedBy,
        'dislikedBy': dislikedBy,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('추천/비추천 실패: $e');
      throw Exception('추천/비추천 처리 중 오류가 발생했습니다: ${e.toString()}');
    }
  }
}

