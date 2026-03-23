import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../model/comment_model.dart';

/// 댓글 관련 Repository (Firestore)
class CommentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 댓글 컬렉션 참조
  CollectionReference get _commentsCollection => _firestore.collection('comments');

  /// 댓글 생성
  Future<CommentModel> createComment({
    required String postId,
    required String content,
    required String authorId,
    String? authorName,
    required bool isAnonymous,
  }) async {
    try {
      final now = DateTime.now();
      final commentRef = _commentsCollection.doc();
      final commentId = commentRef.id;

      final commentData = {
        'id': commentId,
        'postId': postId,
        'content': content,
        'authorId': authorId,
        'authorName': isAnonymous ? null : authorName,
        'isAnonymous': isAnonymous,
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      };

      await commentRef.set(commentData);

      return CommentModel.fromJson({
        ...commentData,
        'createdAt': Timestamp.fromDate(now),
        'updatedAt': Timestamp.fromDate(now),
      });
    } catch (e) {
      debugPrint('댓글 생성 실패: $e');
      throw Exception('댓글 작성 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글의 댓글 목록 가져오기
  Future<List<CommentModel>> getComments(String postId) async {
    try {
      final snapshot = await _commentsCollection
          .where('postId', isEqualTo: postId)
          .orderBy('createdAt', descending: false)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return CommentModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    } catch (e) {
      debugPrint('댓글 목록 가져오기 실패: $e');
      throw Exception('댓글 목록을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 게시글의 댓글 스트림 (실시간 업데이트)
  Stream<List<CommentModel>> getCommentsStream(String postId) {
    return _commentsCollection
        .where('postId', isEqualTo: postId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return CommentModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    });
  }

  /// 댓글 삭제
  Future<void> deleteComment(String commentId) async {
    try {
      await _commentsCollection.doc(commentId).delete();
    } catch (e) {
      debugPrint('댓글 삭제 실패: $e');
      throw Exception('댓글 삭제 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 댓글 수정
  Future<void> updateComment(String commentId, String content) async {
    try {
      await _commentsCollection.doc(commentId).update({
        'content': content,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('댓글 수정 실패: $e');
      throw Exception('댓글 수정 중 오류가 발생했습니다: ${e.toString()}');
    }
  }
}

