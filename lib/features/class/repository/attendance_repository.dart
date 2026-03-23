import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import '../model/attendance_model.dart';
import '../model/class_model.dart';

/// 출석 체크 관련 Repository (Firestore)
class AttendanceRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 출석 체크 컬렉션 참조
  CollectionReference get _attendanceCollection => _firestore.collection('attendance');

  /// 날짜를 날짜만 포함하도록 정규화 (시간을 00:00:00으로 설정)
  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// 출석 체크 (참석/불참)
  Future<void> checkAttendance({
    required String classId,
    required String userId,
    required DateTime classDate,
    required String status, // "attending" or "absent"
  }) async {
    try {
      // 날짜를 정규화 (시간 제거)
      final normalizedDate = _normalizeDate(classDate);
      
      // 기존 출석 체크 찾기
      final existingQuery = await _attendanceCollection
          .where('classId', isEqualTo: classId)
          .where('userId', isEqualTo: userId)
          .where('classDate', isEqualTo: Timestamp.fromDate(normalizedDate))
          .get();

      final now = DateTime.now();

      if (existingQuery.docs.isNotEmpty) {
        // 기존 출석 체크 업데이트
        final docId = existingQuery.docs.first.id;
        await _attendanceCollection.doc(docId).update({
          'status': status,
          'respondedAt': Timestamp.fromDate(now),
        });
        debugPrint('출석 체크 업데이트: classId=$classId, userId=$userId, status=$status, date=$normalizedDate');
      } else {
        // 새 출석 체크 생성
        final docRef = _attendanceCollection.doc();
        await docRef.set({
          'id': docRef.id,
          'classId': classId,
          'userId': userId,
          'classDate': Timestamp.fromDate(normalizedDate),
          'status': status,
          'respondedAt': Timestamp.fromDate(now),
        });
        debugPrint('출석 체크 생성: classId=$classId, userId=$userId, status=$status, date=$normalizedDate');
      }
    } catch (e) {
      debugPrint('출석 체크 실패: $e');
      throw Exception('출석 체크 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 특정 클래스의 출석 현황 스트림
  Stream<List<AttendanceModel>> getAttendanceStream(String classId, DateTime classDate) {
    // 날짜를 정규화 (시간 제거)
    final normalizedDate = _normalizeDate(classDate);
    
    return _attendanceCollection
        .where('classId', isEqualTo: classId)
        .where('classDate', isEqualTo: Timestamp.fromDate(normalizedDate))
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return AttendanceModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    });
  }

  /// 특정 사용자의 출석 현황 스트림
  Stream<List<AttendanceModel>> getUserAttendanceStream(String userId, String classId) {
    return _attendanceCollection
        .where('userId', isEqualTo: userId)
        .where('classId', isEqualTo: classId)
        .orderBy('classDate', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return AttendanceModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    });
  }

  /// 특정 날짜의 출석 현황 가져오기
  Future<List<AttendanceModel>> getAttendanceForDate(String classId, DateTime classDate) async {
    try {
      // 날짜를 정규화 (시간 제거)
      final normalizedDate = _normalizeDate(classDate);
      
      final snapshot = await _attendanceCollection
          .where('classId', isEqualTo: classId)
          .where('classDate', isEqualTo: Timestamp.fromDate(normalizedDate))
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return AttendanceModel.fromJson({
          ...data,
          'id': doc.id,
        });
      }).toList();
    } catch (e) {
      debugPrint('출석 현황 가져오기 실패: $e');
      throw Exception('출석 현황을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }

  /// 특정 사용자의 출석 체크 가져오기
  Future<AttendanceModel?> getUserAttendance({
    required String classId,
    required String userId,
    required DateTime classDate,
  }) async {
    try {
      // 날짜를 정규화 (시간 제거)
      final normalizedDate = _normalizeDate(classDate);
      
      final snapshot = await _attendanceCollection
          .where('classId', isEqualTo: classId)
          .where('userId', isEqualTo: userId)
          .where('classDate', isEqualTo: Timestamp.fromDate(normalizedDate))
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        return null;
      }

      final doc = snapshot.docs.first;
      final data = doc.data() as Map<String, dynamic>;
      return AttendanceModel.fromJson({
        ...data,
        'id': doc.id,
      });
    } catch (e) {
      debugPrint('사용자 출석 체크 가져오기 실패: $e');
      return null;
    }
  }

  /// 수업 시작 후 1시간이 지나면 자동으로 미응답 처리
  Future<void> checkAndAutoMarkAbsent({
    required ClassModel classModel,
    required DateTime classDate,
    required List<String> memberIds,
  }) async {
    try {
      if (classModel.schedules.isEmpty) {
        return; // 수업 시간이 설정되지 않은 경우 처리하지 않음
      }

      final now = DateTime.now();

      // 각 수업 일정에 대해 확인
      for (final schedule in classModel.schedules) {
        // 해당 요일인지 확인
        final classDayOfWeek = classDate.weekday % 7; // 0=일요일, 1=월요일, ...
        if (classDayOfWeek != schedule.dayOfWeek) {
          continue; // 해당 요일이 아니면 건너뛰기
        }

        // 수업 시작 시간 계산
        final timeParts = schedule.time.split(':');
        final classHour = int.parse(timeParts[0]);
        final classMinute = int.parse(timeParts[1]);
        final classDateTime = DateTime(
          classDate.year,
          classDate.month,
          classDate.day,
          classHour,
          classMinute,
        );
        final classEndTime = classDateTime.add(const Duration(hours: 1));

        // 수업 시작 후 1시간이 지났는지 확인
        if (now.isAfter(classEndTime)) {
          // 모든 멤버에 대해 출석 체크 확인
          for (final userId in memberIds) {
            final attendance = await getUserAttendance(
              classId: classModel.id,
              userId: userId,
              classDate: classDate,
            );

            // 미응답인 경우 자동으로 불참 처리
            if (attendance == null || attendance.status == null) {
              await checkAttendance(
                classId: classModel.id,
                userId: userId,
                classDate: classDate,
                status: 'absent',
              );
              debugPrint('자동 불참 처리: classId=${classModel.id}, userId=$userId');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('자동 불참 처리 실패: $e');
      // 에러가 발생해도 앱이 중단되지 않도록 처리
    }
  }

  /// 다음 수업 날짜 계산 (가장 가까운 수업)
  DateTime? getNextClassDate(ClassModel classModel) {
    if (classModel.schedules.isEmpty) {
      return null;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentDayOfWeek = now.weekday % 7; // 0=일요일, 1=월요일, ..., 6=토요일

    DateTime? nearestClassDate;
    int minDays = 999;

    // 모든 수업 일정 중 가장 가까운 수업 찾기
    for (final schedule in classModel.schedules) {
      final targetDayOfWeek = schedule.dayOfWeek;

      // 오늘부터 다음 수업 요일까지의 일수 계산
      int daysUntilNextClass = (targetDayOfWeek - currentDayOfWeek) % 7;
      
      if (daysUntilNextClass == 0) {
        // 오늘이 수업 요일인 경우, 오늘 수업 시간이 지났는지 확인
        final timeParts = schedule.time.split(':');
        final classHour = int.parse(timeParts[0]);
        final classMinute = int.parse(timeParts[1]);
        final classTimeToday = DateTime(now.year, now.month, now.day, classHour, classMinute);
        
        if (now.isAfter(classTimeToday.add(const Duration(hours: 1)))) {
          // 오늘 수업 시간이 지났으면 다음 주로
          daysUntilNextClass = 7;
        } else {
          // 오늘이 수업 날짜
          if (nearestClassDate == null || classTimeToday.isBefore(nearestClassDate)) {
            nearestClassDate = classTimeToday;
            minDays = 0;
          }
          continue;
        }
      }

      final nextClassDate = today.add(Duration(days: daysUntilNextClass));
      final timeParts = schedule.time.split(':');
      final classHour = int.parse(timeParts[0]);
      final classMinute = int.parse(timeParts[1]);
      
      final classDateTime = DateTime(
        nextClassDate.year,
        nextClassDate.month,
        nextClassDate.day,
        classHour,
        classMinute,
      );

      if (daysUntilNextClass < minDays || 
          (daysUntilNextClass == minDays && nearestClassDate != null && classDateTime.isBefore(nearestClassDate))) {
        nearestClassDate = classDateTime;
        minDays = daysUntilNextClass;
      }
    }

    return nearestClassDate;
  }


  /// 모든 클래스의 출석 현황 가져오기 (매니저용)
  Future<Map<String, List<AttendanceModel>>> getAllClassesAttendance({
    required DateTime classDate,
  }) async {
    try {
      // 날짜를 정규화 (시간 제거)
      final normalizedDate = _normalizeDate(classDate);
      
      final snapshot = await _attendanceCollection
          .where('classDate', isEqualTo: Timestamp.fromDate(normalizedDate))
          .get();

      final Map<String, List<AttendanceModel>> result = {};
      
      for (final doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final attendance = AttendanceModel.fromJson({
          ...data,
          'id': doc.id,
        });
        
        final classId = attendance.classId;
        if (!result.containsKey(classId)) {
          result[classId] = [];
        }
        result[classId]!.add(attendance);
      }

      return result;
    } catch (e) {
      debugPrint('모든 클래스 출석 현황 가져오기 실패: $e');
      throw Exception('출석 현황을 가져오는 중 오류가 발생했습니다: ${e.toString()}');
    }
  }
}

