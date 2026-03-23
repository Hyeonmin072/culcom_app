import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/repository/user_repository.dart';
import '../../auth/model/user_model.dart';
import '../model/class_model.dart';
import '../model/attendance_model.dart';
import '../repository/class_repository.dart';
import '../repository/attendance_repository.dart';

/// 클래스 상세 화면
class ClassDetailScreen extends ConsumerWidget {
  final String classId;

  const ClassDetailScreen({
    super.key,
    required this.classId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;
    final classRepository = ClassRepository();
    final userRepository = UserRepository();

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '클래스 상세',
        showBackButton: true,
      ),
      body: FutureBuilder<ClassModel?>(
        future: classRepository.getClass(classId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('오류: ${snapshot.error}'),
            );
          }

          final classItem = snapshot.data;
          if (classItem == null) {
            return const Center(
              child: Text('클래스를 찾을 수 없습니다'),
            );
          }

          final isMember = currentUser != null && classItem.memberIds.contains(currentUser.id);
          final isLeader = currentUser != null && classItem.leaderId == currentUser.id;
          final isManager = currentUser?.isManager ?? false;
          final isAdmin = currentUser?.isAdmin ?? false;
          final canViewAttendance = isLeader || isManager || isAdmin;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 클래스 정보 카드
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 클래스 이름
                        Text(
                          classItem.name,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        // 레벨
                        Chip(
                          label: Text(classItem.level),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        ),
                        if (classItem.schedules.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          ...classItem.schedules.map((schedule) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.schedule,
                                    size: 18,
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _getDayOfWeekName(schedule.dayOfWeek) + ' ${schedule.time}',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                        if (classItem.description != null && classItem.description!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            classItem.description!,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // 멤버 목록
                Text(
                  '멤버 (${classItem.memberIds.length}명)',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                StreamBuilder<List<UserModel>>(
                  stream: userRepository.getAllUsersStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final allUsers = snapshot.data ?? [];
                    final members = allUsers
                        .where((user) => classItem.memberIds.contains(user.id))
                        .toList();

                    if (members.isEmpty) {
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Center(
                            child: Text(
                              '멤버가 없습니다',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ),
                      );
                    }

                    return Card(
                      child: Column(
                        children: members.map((member) {
                          final isClassLeader = member.id == classItem.leaderId;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                              backgroundImage: member.profileImageUrl != null
                                  ? CachedNetworkImageProvider(member.profileImageUrl!)
                                  : null,
                              child: member.profileImageUrl == null
                                  ? Icon(
                                      Icons.person,
                                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                                    )
                                  : null,
                            ),
                            title: Row(
                              children: [
                                Text(member.name),
                                if (isClassLeader) ...[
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
                            subtitle: Text(member.email),
                          );
                        }).toList(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                // 출석 현황 (리더/매니저만)
                if (canViewAttendance) ...[
                  Text(
                    '출석 현황',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  _buildAttendanceStatusSection(context, classItem),
                  const SizedBox(height: 16),
                ],
                // 액션 버튼
                if (currentUser != null) ...[
                  // 매니저는 클래스 신청 불가 (출석 현황만 확인)
                  if (!isMember && !isLeader && !isManager && !isAdmin)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          try {
                            await classRepository.applyToClass(
                              classId: classId,
                              userId: currentUser.id,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('클래스 신청이 완료되었습니다')),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(e.toString().replaceAll('Exception: ', '')),
                                ),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text('클래스 신청하기'),
                      ),
                    ),
                  if (isLeader)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          context.go(AppRouter.classManagePath);
                        },
                        icon: const Icon(Icons.settings),
                        label: const Text('클래스 관리'),
                      ),
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _getDayOfWeekName(int dayOfWeek) {
    const days = ['일요일', '월요일', '화요일', '수요일', '목요일', '금요일', '토요일'];
    return days[dayOfWeek];
  }

  /// 출석 현황 섹션
  Widget _buildAttendanceStatusSection(BuildContext context, ClassModel classItem) {
    final attendanceRepository = AttendanceRepository();
    DateTime selectedDate = DateTime.now();

    return StatefulBuilder(
      builder: (context, setState) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 날짜 선택
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final pickedDate = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (pickedDate != null) {
                        setState(() {
                          selectedDate = pickedDate;
                        });
                      }
                    },
                    icon: const Icon(Icons.calendar_today),
                    label: Text(DateFormat('yyyy년 MM월 dd일').format(selectedDate)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    context.push(
                      AppRouter.attendanceStatusPath,
                    );
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('상세 보기'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // 출석 현황 스트림
            StreamBuilder<List<AttendanceModel>>(
              stream: attendanceRepository.getAttendanceStream(classItem.id, selectedDate),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final attendances = snapshot.data ?? [];
                final allMemberIds = classItem.memberIds;
                
                // 출석률 계산
                final attendingCount = attendances.where((a) => a.status == 'attending').length;
                final absentCount = attendances.where((a) => a.status == 'absent').length;
                final noResponseCount = allMemberIds.length - attendances.length;
                final totalCount = allMemberIds.length;
                final attendanceRate = totalCount > 0 ? (attendingCount / totalCount * 100) : 0.0;

                return Card(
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
                            _buildStatItem(context, '참석', attendingCount, Colors.green),
                            _buildStatItem(context, '불참', absentCount, Colors.red),
                            _buildStatItem(context, '미응답', noResponseCount, Colors.grey),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  /// 통계 아이템
  Widget _buildStatItem(BuildContext context, String label, int count, Color color) {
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
}

