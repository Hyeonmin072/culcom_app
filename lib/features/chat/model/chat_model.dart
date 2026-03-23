import 'package:cloud_firestore/cloud_firestore.dart';

/// 채팅방 모델
/// 클래스별, 권한별 채팅방을 관리
class ChatRoomModel {
  final String id;
  final String name; // 채팅방 이름
  final String type; // "class", "level", "branch"
  final String? classId; // 클래스별 채팅방일 경우
  final String? level; // 레벨별 채팅방일 경우
  final String? branchId; // 지점별 채팅방일 경우
  final DateTime createdAt;

  const ChatRoomModel({
    required this.id,
    required this.name,
    required this.type,
    this.classId,
    this.level,
    this.branchId,
    required this.createdAt,
  });

  factory ChatRoomModel.fromJson(Map<String, dynamic> json) {
    return ChatRoomModel(
      id: json['id'] as String,
      name: json['name'] as String,
      type: json['type'] as String,
      classId: json['classId'] as String?,
      level: json['level'] as String?,
      branchId: json['branchId'] as String?,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'classId': classId,
      'level': level,
      'branchId': branchId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

/// 채팅 메시지 모델
class ChatMessageModel {
  final String id;
  final String roomId; // 채팅방 ID
  final String senderId; // 발신자 ID
  final String senderName; // 발신자 이름
  final String? senderProfileImageUrl; // 발신자 프로필 이미지 URL
  final String content; // 메시지 내용
  final DateTime createdAt;
  final bool isRead; // 읽음 여부

  const ChatMessageModel({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.senderName,
    this.senderProfileImageUrl,
    required this.content,
    required this.createdAt,
    this.isRead = false,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] as String,
      roomId: json['roomId'] as String,
      senderId: json['senderId'] as String,
      senderName: json['senderName'] as String,
      senderProfileImageUrl: json['senderProfileImageUrl'] as String?,
      content: json['content'] as String,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'roomId': roomId,
      'senderId': senderId,
      'senderName': senderName,
      'senderProfileImageUrl': senderProfileImageUrl,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'isRead': isRead,
    };
  }
}
