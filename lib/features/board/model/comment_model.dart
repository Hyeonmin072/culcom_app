import 'package:cloud_firestore/cloud_firestore.dart';

/// 댓글 모델
class CommentModel {
  final String id;
  final String postId; // 게시글 ID
  final String content; // 댓글 내용
  final String authorId; // 작성자 ID
  final String? authorName; // 작성자 이름 (익명일 경우 null)
  final bool isAnonymous; // 익명 여부
  final DateTime createdAt;
  final DateTime updatedAt;

  const CommentModel({
    required this.id,
    required this.postId,
    required this.content,
    required this.authorId,
    this.authorName,
    required this.isAnonymous,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['id'] as String,
      postId: json['postId'] as String,
      content: json['content'] as String,
      authorId: json['authorId'] as String,
      authorName: json['authorName'] as String?,
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      updatedAt: (json['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'postId': postId,
      'content': content,
      'authorId': authorId,
      'authorName': authorName,
      'isAnonymous': isAnonymous,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

