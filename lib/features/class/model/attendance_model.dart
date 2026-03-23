import 'package:cloud_firestore/cloud_firestore.dart';

/// 출석 체크 모델
class AttendanceModel {
  final String id;
  final String classId;
  final String userId;
  final DateTime classDate; // 수업 날짜
  final String? status; // "attending", "absent", null (미응답)
  final DateTime? respondedAt; // 응답한 시간

  const AttendanceModel({
    required this.id,
    required this.classId,
    required this.userId,
    required this.classDate,
    this.status,
    this.respondedAt,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'] as String,
      classId: json['classId'] as String,
      userId: json['userId'] as String,
      classDate: (json['classDate'] as Timestamp).toDate(),
      status: json['status'] as String?,
      respondedAt: json['respondedAt'] != null
          ? (json['respondedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'classId': classId,
      'userId': userId,
      'classDate': Timestamp.fromDate(classDate),
      'status': status,
      'respondedAt': respondedAt != null
          ? Timestamp.fromDate(respondedAt!)
          : null,
    };
  }
}

