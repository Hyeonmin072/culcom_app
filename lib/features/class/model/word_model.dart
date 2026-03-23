import 'package:cloud_firestore/cloud_firestore.dart';

/// 단어장 모델
class WordModel {
  final String id;
  final String classId;
  final String word; // 단어
  final String meaning; // 의미
  final String? example; // 예문 (선택적)
  final DateTime createdAt;

  const WordModel({
    required this.id,
    required this.classId,
    required this.word,
    required this.meaning,
    this.example,
    required this.createdAt,
  });

  factory WordModel.fromJson(Map<String, dynamic> json) {
    return WordModel(
      id: json['id'] as String,
      classId: json['classId'] as String,
      word: json['word'] as String,
      meaning: json['meaning'] as String,
      example: json['example'] as String?,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'classId': classId,
      'word': word,
      'meaning': meaning,
      'example': example,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

