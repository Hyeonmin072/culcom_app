import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../model/chat_model.dart';
import '../../class/model/class_model.dart';
import '../../auth/model/user_model.dart';

/// 채팅 관련 Repository
class ChatRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 채팅방 컬렉션 참조
  CollectionReference get _chatRoomsCollection => _firestore.collection('chatRooms');

  /// 메시지 컬렉션 참조
  CollectionReference get _messagesCollection => _firestore.collection('messages');

  /// ==========================================
  /// 채팅방 관련 메서드
  /// ==========================================

  /// 클래스 채팅방 가져오기 (없으면 생성)
  Future<ChatRoomModel> getOrCreateClassChatRoom(ClassModel classModel) async {
    try {
      // 이미 존재하는 채팅방 확인
      final query = await _chatRoomsCollection
          .where('type', isEqualTo: 'class')
          .where('classId', isEqualTo: classModel.id)
          .get();

      if (query.docs.isNotEmpty) {
        return ChatRoomModel.fromJson({
          ...query.docs.first.data() as Map<String, dynamic>,
          'id': query.docs.first.id,
        });
      }

      // 새 채팅방 생성
      final roomRef = _chatRoomsCollection.doc();
      final roomData = {
        'id': roomRef.id,
        'name': '${classModel.name} 채팅방',
        'type': 'class',
        'classId': classModel.id,
        'branchId': classModel.branchId,
        'createdAt': Timestamp.now(),
      };

      await roomRef.set(roomData);
      debugPrint('채팅방 생성: ${roomRef.id}');

      return ChatRoomModel.fromJson({...roomData, 'id': roomRef.id});
    } catch (e) {
      debugPrint('채팅방 생성 실패: $e');
      rethrow;
    }
  }

  /// 레벨별 채팅방 가져오기 (없으면 생성)
  Future<ChatRoomModel> getOrCreateLevelChatRoom(String level) async {
    try {
      final query = await _chatRoomsCollection
          .where('type', isEqualTo: 'level')
          .where('level', isEqualTo: level)
          .get();

      if (query.docs.isNotEmpty) {
        return ChatRoomModel.fromJson({
          ...query.docs.first.data() as Map<String, dynamic>,
          'id': query.docs.first.id,
        });
      }

      final roomRef = _chatRoomsCollection.doc();
      final roomData = {
        'id': roomRef.id,
        'name': '$level 레벨 채팅방',
        'type': 'level',
        'level': level,
        'createdAt': Timestamp.now(),
      };

      await roomRef.set(roomData);
      debugPrint('레벨 채팅방 생성: ${roomRef.id}');

      return ChatRoomModel.fromJson({...roomData, 'id': roomRef.id});
    } catch (e) {
      debugPrint('레벨 채팅방 생성 실패: $e');
      rethrow;
    }
  }

  /// 지점별 채팅방 가져오기 (없으면 생성) - 매니저용
  Future<ChatRoomModel> getOrCreateBranchChatRoom(String branchId) async {
    try {
      final query = await _chatRoomsCollection
          .where('type', isEqualTo: 'branch')
          .where('branchId', isEqualTo: branchId)
          .get();

      if (query.docs.isNotEmpty) {
        return ChatRoomModel.fromJson({
          ...query.docs.first.data() as Map<String, dynamic>,
          'id': query.docs.first.id,
        });
      }

      final roomRef = _chatRoomsCollection.doc();
      final roomData = {
        'id': roomRef.id,
        'name': '관리 채팅방',
        'type': 'branch',
        'branchId': branchId,
        'createdAt': Timestamp.now(),
      };

      await roomRef.set(roomData);
      debugPrint('지점 채팅방 생성: ${roomRef.id}');

      return ChatRoomModel.fromJson({...roomData, 'id': roomRef.id});
    } catch (e) {
      debugPrint('지점 채팅방 생성 실패: $e');
      rethrow;
    }
  }

  /// 사용자의 접근 가능한 채팅방 목록 가져오기
  Future<List<ChatRoomModel>> getUserAccessibleChatRooms(UserModel user, List<ClassModel> userClasses) async {
    try {
      final List<ChatRoomModel> rooms = [];

      // 1. 클래스별 채팅방 (사용자가 소속된 클래스)
      for (final classModel in userClasses) {
        final room = await getOrCreateClassChatRoom(classModel);
        rooms.add(room);
      }

      // 2. 레벨별 채팅방 (리더 이상만)
      if (user.isLeader || user.isManager || user.isAdmin) {
        final levelRoom = await getOrCreateLevelChatRoom(user.level);
        if (!rooms.any((r) => r.id == levelRoom.id)) {
          rooms.add(levelRoom);
        }
      }

      // 3. 지점별 채팅방 (매니저/관리자만)
      if ((user.isManager || user.isAdmin) && user.branchId != null) {
        final branchRoom = await getOrCreateBranchChatRoom(user.branchId!);
        if (!rooms.any((r) => r.id == branchRoom.id)) {
          rooms.add(branchRoom);
        }
      }

      return rooms;
    } catch (e) {
      debugPrint('채팅방 목록 가져오기 실패: $e');
      rethrow;
    }
  }

  /// 채팅방 스트림
  Stream<List<ChatRoomModel>> getUserAccessibleChatRoomsStream(UserModel user, Stream<List<ClassModel>> classesStream) {
    // 클래스 목록 스트림과 결합하여 채팅방 목록 스트림 생성
    // 실시간 업데이트를 위해 복잡한 로직이 필요할 수 있음
    // 여기서는 간단하게 정적으로 처리
    return classesStream.asyncMap((classes) async {
      return getUserAccessibleChatRooms(user, classes);
    });
  }

  /// ==========================================
  /// 메시지 관련 메서드
  /// ==========================================

  /// 메시지 전송
  Future<void> sendMessage({
    required String roomId,
    required String senderId,
    required String senderName,
    String? senderProfileImageUrl,
    required String content,
  }) async {
    try {
      final messageRef = _messagesCollection.doc();
      final messageData = {
        'id': messageRef.id,
        'roomId': roomId,
        'senderId': senderId,
        'senderName': senderName,
        if (senderProfileImageUrl != null) 'senderProfileImageUrl': senderProfileImageUrl,
        'content': content.trim(),
        'createdAt': Timestamp.now(),
        'isRead': false,
      };

      await messageRef.set(messageData);
      debugPrint('메시지 전송: ${messageRef.id}');

      // 채팅방 최근 메시지 시간 업데이트 (선택사항)
      await _chatRoomsCollection.doc(roomId).update({
        'lastMessageAt': Timestamp.now(),
      });
    } catch (e) {
      debugPrint('메시지 전송 실패: $e');
      rethrow;
    }
  }

  /// 채팅방 메시지 스트림
  Stream<List<ChatMessageModel>> getMessagesStream(String roomId) {
    return _messagesCollection
        .where('roomId', isEqualTo: roomId)
        .orderBy('createdAt', descending: true) // 최신 것부터 (채팅은 최신 메시지가 하단에)
        .limit(100)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return ChatMessageModel.fromJson({...data, 'id': doc.id});
      }).toList();
    });
  }

  /// 특정 채팅방의 미확인 메시지 수
  Stream<int> getUnreadMessageCount(String roomId, String userId) {
    return _messagesCollection
        .where('roomId', isEqualTo: roomId)
        .where('isRead', isEqualTo: false)
        .where('senderId', isNotEqualTo: userId)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// 메시지 읽음 처리
  Future<void> markMessagesAsRead(String roomId, String userId) async {
    try {
      final batch = _firestore.batch();
      final snapshot = await _messagesCollection
          .where('roomId', isEqualTo: roomId)
          .where('isRead', isEqualTo: false)
          .where('senderId', isNotEqualTo: userId)
          .limit(50) // 배치 처리 제한
          .get();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
      debugPrint('메시지 읽음 처리 완료: ${snapshot.docs.length}개');
    } catch (e) {
      debugPrint('메시지 읽음 처리 실패: $e');
    }
  }

  /// 메시지 삭제 (작성자 또는 admin/manager만)
  Future<void> deleteMessage(String messageId) async {
    try {
      await _messagesCollection.doc(messageId).delete();
      debugPrint('메시지 삭제: $messageId');
    } catch (e) {
      debugPrint('메시지 삭제 실패: $e');
      rethrow;
    }
  }
}
