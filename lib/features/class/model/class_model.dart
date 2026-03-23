import 'package:cloud_firestore/cloud_firestore.dart';

/// 클래스 수업 일정
class ClassSchedule {
  final int dayOfWeek; // 요일 (0=일요일, 1=월요일, ..., 6=토요일)
  final String time; // 시간 (HH:mm 형식, 예: "19:00")

  const ClassSchedule({
    required this.dayOfWeek,
    required this.time,
  });

  factory ClassSchedule.fromJson(Map<String, dynamic> json) {
    return ClassSchedule(
      dayOfWeek: json['dayOfWeek'] as int,
      time: json['time'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dayOfWeek': dayOfWeek,
      'time': time,
    };
  }
}

/// 클래스 모델
class ClassModel {
  final String id;
  final String name;
  final String branchId;
  final String leaderId; // 리더 사용자 ID
  final String level; // 레벨 (예: "초급", "중급", "고급")
  final String? description; // 클래스 설명
  final String? imageUrl; // 클래스 이미지 URL
  final List<String> memberIds; // 멤버 사용자 ID 목록
  final List<ClassSchedule> schedules; // 수업 일정 목록 (여러 개 가능)
  final DateTime createdAt;

  const ClassModel({
    required this.id,
    required this.name,
    required this.branchId,
    required this.leaderId,
    required this.level,
    this.description,
    this.imageUrl,
    required this.memberIds,
    this.schedules = const [],
    required this.createdAt,
  });

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    List<ClassSchedule> schedules = [];
    if (json['schedules'] != null) {
      schedules = (json['schedules'] as List)
          .map((e) => ClassSchedule.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (json['classDayOfWeek'] != null && json['classTime'] != null) {
      // 기존 데이터 호환성 (단일 수업 시간)
      schedules = [
        ClassSchedule(
          dayOfWeek: json['classDayOfWeek'] as int,
          time: json['classTime'] as String,
        ),
      ];
    }
    
    return ClassModel(
      id: json['id'] as String,
      name: json['name'] as String,
      branchId: json['branchId'] as String,
      leaderId: json['leaderId'] as String,
      level: json['level'] as String,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      memberIds: List<String>.from(json['memberIds'] as List),
      schedules: schedules,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'branchId': branchId,
      'leaderId': leaderId,
      'level': level,
      'description': description,
      'imageUrl': imageUrl,
      'memberIds': memberIds,
      'schedules': schedules.map((s) => s.toJson()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// 클래스 신청 모델
class ClassApplicationModel {
  final String id;
  final String classId;
  final String userId;
  final String status; // "pending", "accepted", "rejected"
  final DateTime createdAt;

  const ClassApplicationModel({
    required this.id,
    required this.classId,
    required this.userId,
    required this.status,
    required this.createdAt,
  });

  factory ClassApplicationModel.fromJson(Map<String, dynamic> json) {
    return ClassApplicationModel(
      id: json['id'] as String,
      classId: json['classId'] as String,
      userId: json['userId'] as String,
      status: json['status'] as String,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'classId': classId,
      'userId': userId,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

