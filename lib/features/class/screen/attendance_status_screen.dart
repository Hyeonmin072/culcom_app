import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/repository/user_repository.dart';
import '../../auth/model/user_model.dart';
import '../model/class_model.dart';
import '../model/attendance_model.dart';
import '../repository/class_repository.dart';
import '../repository/attendance_repository.dart';

/// 출석 현황 화면 (매니저용)
class AttendanceStatusScreen extends ConsumerStatefulWidget {
  const AttendanceStatusScreen({super.key});

  @override
  ConsumerState<AttendanceStatusScreen> createState() => _AttendanceStatusScreenState();
}

class _AttendanceStatusScreenState extends ConsumerState<AttendanceStatusScreen> {
  final _classRepository = ClassRepository();
  final _attendanceRepository = AttendanceRepository();
  final _userRepository = UserRepository();
  DateTime _selectedDate = DateTime.now();
  String? _selectedClassId;

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    // 매니저 권한 체크
    if (currentUser == null || (!currentUser.isManager && !currentUser.isAdmin)) {
      return Scaffold(
        appBar: AppBarWithProfile(
          title: '출석 현황',
          showBackButton: true,
        ),
        body: const Center(
          child: Text('매니저 권한이 필요합니다'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '출석 현황',
        showBackButton: true,
      ),
      body: Column(
        children: [
          // 필터 섹션
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  // 날짜 선택
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final pickedDate = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );
                            if (pickedDate != null) {
                              setState(() {
                                _selectedDate = pickedDate;
                              });
                            }
                          },
                          icon: const Icon(Icons.calendar_today),
                          label: Text(DateFormat('yyyy년 MM월 dd일').format(_selectedDate)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 클래스 선택
                  StreamBuilder<List<ClassModel>>(
                    stream: _classRepository.getClassesStream(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final classes = snapshot.data ?? [];
                      return DropdownButtonFormField<String>(
                        value: _selectedClassId,
                        decoration: const InputDecoration(
                          labelText: '전체 클래스',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('전체 클래스'),
                          ),
                          ...classes.map((classItem) {
                            return DropdownMenuItem<String>(
                              value: classItem.id,
                              child: Text(classItem.name),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedClassId = value;
                          });
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          // 출석 현황 리스트
          Expanded(
            child: _buildAttendanceList(currentUser),
          ),
        ],
      ),
    );
  }

  /// 출석 현황 리스트
  Widget _buildAttendanceList(UserModel currentUser) {
    if (_selectedClassId != null) {
      // 특정 클래스의 출석 현황
      return FutureBuilder<ClassModel?>(
        future: _classRepository.getClass(_selectedClassId!),
        builder: (context, classSnapshot) {
          if (classSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final classModel = classSnapshot.data;
          if (classModel == null) {
            return const Center(child: Text('클래스를 찾을 수 없습니다'));
          }

          return StreamBuilder<List<AttendanceModel>>(
            stream: _attendanceRepository.getAttendanceStream(classModel.id, _selectedDate),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final attendances = snapshot.data ?? [];
              final allMemberIds = classModel.memberIds;
              
              // 출석률 계산
              final attendingCount = attendances.where((a) => a.status == 'attending').length;
              final absentCount = attendances.where((a) => a.status == 'absent').length;
              final noResponseCount = allMemberIds.length - attendances.length;
              final totalCount = allMemberIds.length;
              final attendanceRate = totalCount > 0 ? (attendingCount / totalCount * 100) : 0.0;

              return Column(
                children: [
                  // 통계 카드
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          children: [
                            Text(
                              '출석률',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                                  ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${attendanceRate.toStringAsFixed(1)}%',
                              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                                  ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildStatItem('참석', attendingCount, Colors.green),
                                _buildStatItem('불참', absentCount, Colors.red),
                                _buildStatItem('미응답', noResponseCount, Colors.grey),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // 멤버별 출석 현황
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: allMemberIds.length,
                      itemBuilder: (context, index) {
                        final userId = allMemberIds[index];
                        final attendance = attendances.firstWhere(
                          (a) => a.userId == userId,
                          orElse: () => AttendanceModel(
                            id: '',
                            classId: classModel.id,
                            userId: userId,
                            classDate: _selectedDate,
                            status: null,
                            respondedAt: null,
                          ),
                        );

                        return FutureBuilder<UserModel?>(
                          future: _userRepository.getUser(userId),
                          builder: (context, userSnapshot) {
                            final user = userSnapshot.data;
                            final isLeader = user?.id == classModel.leaderId;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                  backgroundImage: user?.profileImageUrl != null
                                      ? NetworkImage(user!.profileImageUrl!)
                                      : null,
                                  child: user?.profileImageUrl == null
                                      ? Icon(
                                          Icons.person,
                                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                                        )
                                      : null,
                                ),
                                title: Row(
                                  children: [
                                    Text(user?.name ?? '알 수 없음'),
                                    if (isLeader) ...[
                                      const SizedBox(width: 8),
                                      Chip(
                                        label: const Text('리더'),
                                        padding: EdgeInsets.zero,
                                        visualDensity: VisualDensity.compact,
                                        labelStyle: const TextStyle(fontSize: 10),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: attendance.respondedAt != null
                                    ? Text(
                                        DateFormat('MM/dd HH:mm').format(attendance.respondedAt!),
                                      )
                                    : null,
                                trailing: _buildStatusChip(attendance.status),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      );
    } else {
      // 전체 클래스의 출석 현황
      return FutureBuilder<Map<String, List<AttendanceModel>>>(
        future: _attendanceRepository.getAllClassesAttendance(classDate: _selectedDate),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final allAttendances = snapshot.data ?? {};

          return StreamBuilder<List<ClassModel>>(
            stream: _classRepository.getClassesStream(),
            builder: (context, classSnapshot) {
              if (classSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final classes = classSnapshot.data ?? [];

              if (classes.isEmpty) {
                return const Center(child: Text('클래스가 없습니다'));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: classes.length,
                itemBuilder: (context, index) {
                  final classModel = classes[index];
                  final classAttendances = allAttendances[classModel.id] ?? [];
                  final attendingCount = classAttendances.where((a) => a.status == 'attending').length;
                  final totalCount = classModel.memberIds.length;
                  final attendanceRate = totalCount > 0 ? (attendingCount / totalCount * 100) : 0.0;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _selectedClassId = classModel.id;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    classModel.name,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                                Text(
                                  '${attendanceRate.toStringAsFixed(1)}%',
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Chip(
                                  label: Text('참석: $attendingCount'),
                                  padding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                ),
                                const SizedBox(width: 8),
                                Chip(
                                  label: Text('전체: $totalCount'),
                                  padding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      );
    }
  }

  /// 통계 아이템
  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
        Text(
          '$count',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: color,
          ),
        ),
      ],
    );
  }

  /// 출석 상태 칩
  Widget _buildStatusChip(String? status) {
    if (status == null) {
      return Chip(
        label: const Text('미응답'),
        backgroundColor: Colors.grey[300],
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      );
    } else if (status == 'attending') {
      return Chip(
        label: const Text('참석'),
        backgroundColor: Colors.green[100],
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      );
    } else {
      return Chip(
        label: const Text('불참'),
        backgroundColor: Colors.red[100],
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      );
    }
  }
}

