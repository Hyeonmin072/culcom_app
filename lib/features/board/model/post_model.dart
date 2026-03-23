import 'package:cloud_firestore/cloud_firestore.dart';

/// 게시글 모델
class PostModel {
  final String id;
  final String title;
  final String content;
  final String authorId;
  final String? authorName; // 익명일 경우 null
  final bool isAnonymous; // 익명 여부
  final String type; // "branch", "class", "level" (지점별, 클래스별, 레벨별)
  final String? branchId; // 지점별 게시판일 경우
  final String? classId; // 클래스별 게시판일 경우
  final String? level; // 레벨별 게시판일 경우
  final List<String> imageUrls; // 이미지 URL 목록
  final List<String> likedBy; // 추천한 사용자 ID 목록
  final List<String> dislikedBy; // 비추천한 사용자 ID 목록
  final DateTime createdAt;
  final DateTime updatedAt;

  const PostModel({
    required this.id,
    required this.title,
    required this.content,
    required this.authorId,
    this.authorName,
    required this.isAnonymous,
    required this.type,
    this.branchId,
    this.classId,
    this.level,
    this.imageUrls = const [],
    this.likedBy = const [],
    this.dislikedBy = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    return PostModel(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      authorId: json['authorId'] as String,
      authorName: json['authorName'] as String?,
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      type: json['type'] as String,
      branchId: json['branchId'] as String?,
      classId: json['classId'] as String?,
      level: json['level'] as String?,
      imageUrls: (json['imageUrls'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      likedBy: (json['likedBy'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      dislikedBy: (json['dislikedBy'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      updatedAt: (json['updatedAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'authorId': authorId,
      'authorName': authorName,
      'isAnonymous': isAnonymous,
      'type': type,
      'branchId': branchId,
      'classId': classId,
      'level': level,
      'imageUrls': imageUrls,
      'likedBy': likedBy,
      'dislikedBy': dislikedBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

