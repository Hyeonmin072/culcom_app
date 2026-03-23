import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../model/class_model.dart';
import '../repository/class_repository.dart';
import '../repository/attendance_repository.dart';
import '../model/attendance_model.dart';

/// 출석 체크 화면
class AttendanceCheckScreen extends ConsumerStatefulWidget {
  const AttendanceCheckScreen({super.key});

  @override
  ConsumerState<AttendanceCheckScreen> createState() => _AttendanceCheckScreenState();
}

class _AttendanceCheckScreenState extends ConsumerState<AttendanceCheckScreen> {
  final _classRepository = ClassRepository();
  final _attendanceRepository = AttendanceRepository();
  String? _selectedClassId;
  ClassModel? _selectedClass;
  AttendanceModel? _currentAttendance;
  DateTime? _nextClassDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkAutoMarkAbsent();
  }

  /// 자동 불참 처리 확인
  Future<void> _checkAutoMarkAbsent() async {
    final currentUserAsync = ref.read(currentUserProvider);
    final currentUser = currentUserAsync.value;
    if (currentUser == null) return;

    try {
      final classes = await _classRepository.getUserClasses(currentUser.id);
      for (final classModel in classes) {
        if (classModel.schedules.isNotEmpty) {
          final nextDate = _attendanceRepository.getNextClassDate(classModel);
          if (nextDate != null) {
            // 어제 날짜도 확인 (지난 수업)
            final yesterday = DateTime.now().subtract(const Duration(days: 1));
            await _attendanceRepository.checkAndAutoMarkAbsent(
              classModel: classModel,
              classDate: yesterday,
              memberIds: classModel.memberIds,
            );
          }
        }
      }
    } catch (e) {
      debugPrint('자동 불참 처리 확인 실패: $e');
    }
  }

  /// 클래스 선택 시
  Future<void> _onClassSelected(String classId) async {
    setState(() {
      _selectedClassId = classId;
      _isLoading = true;
    });

    try {
      final classModel = await _classRepository.getClass(classId);
      if (classModel == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('클래스를 찾을 수 없습니다')),
          );
        }
        return;
      }

      final nextDate = _attendanceRepository.getNextClassDate(classModel);
      AttendanceModel? attendance;
      
      if (nextDate != null) {
        final currentUser = ref.read(currentUserProvider).value;
        if (currentUser != null) {
          attendance = await _attendanceRepository.getUserAttendance(
            classId: classId,
            userId: currentUser.id,
            classDate: nextDate,
          );
        }
      }

      setState(() {
        _selectedClass = classModel;
        _nextClassDate = nextDate;
        _currentAttendance = attendance;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('클래스 정보를 불러오는 중 오류가 발생했습니다: $e')),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  /// 출석 체크
  Future<void> _checkAttendance(String status) async {
    if (_selectedClass == null || _nextClassDate == null) {
      return;
    }

    final currentUser = ref.read(currentUserProvider).value;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('로그인이 필요합니다')),
        );
      }
      return;
    }

    // 출석 체크 가능 시간 확인 (수업 시작 후 1시간까지)
    final now = DateTime.now();
    final checkEndTime = _nextClassDate!.add(const Duration(hours: 1));
    
    if (now.isAfter(checkEndTime)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('출석 체크 시간이 지났습니다')),
        );
      }
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _attendanceRepository.checkAttendance(
        classId: _selectedClass!.id,
        userId: currentUser.id,
        classDate: _nextClassDate!,
        status: status,
      );

      // 출석 체크 정보 다시 불러오기
      final attendance = await _attendanceRepository.getUserAttendance(
        classId: _selectedClass!.id,
        userId: currentUser.id,
        classDate: _nextClassDate!,
      );

      if (mounted) {
        setState(() {
          _currentAttendance = attendance;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(status == 'attending' ? '참석으로 체크되었습니다' : '불참으로 체크되었습니다')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('출석 체크 중 오류가 발생했습니다: $e')),
        );
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '출석 체크',
        showBackButton: true,
      ),
      body: currentUserAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('로그인이 필요합니다'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 클래스 선택
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '클래스 선택',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 12),
                        StreamBuilder<List<ClassModel>>(
                          stream: _classRepository.getUserClassesStream(user.id),
                          builder: (context, snapshot) {
                            if (snapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            final classes = snapshot.data ?? [];
                            if (classes.isEmpty) {
                              return const Center(
                                child: Text('참여 중인 클래스가 없습니다'),
                              );
                            }

                            return DropdownButtonFormField<String>(
                              value: _selectedClassId,
                              decoration: const InputDecoration(
                                labelText: '클래스를 선택하세요',
                                border: OutlineInputBorder(),
                              ),
                              items: classes.map((classItem) {
                                return DropdownMenuItem<String>(
                                  value: classItem.id,
                                  child: Text(classItem.name),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  _onClassSelected(value);
                                }
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // 출석 체크 정보
                if (_selectedClass != null && _nextClassDate != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedClass!.name,
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule,
                                size: 18,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _formatDateTime(_nextClassDate!),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // 출석 체크 가능 시간 안내
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  size: 18,
                                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '수업 시작 후 1시간까지 출석 체크가 가능합니다',
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          // 현재 출석 상태
                          if (_currentAttendance != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: _currentAttendance!.status == 'attending'
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: _currentAttendance!.status == 'attending'
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _currentAttendance!.status == 'attending'
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    color: _currentAttendance!.status == 'attending'
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _currentAttendance!.status == 'attending'
                                        ? '참석으로 체크됨'
                                        : '불참으로 체크됨',
                                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: _currentAttendance!.status == 'attending'
                                              ? Colors.green
                                              : Colors.red,
                                        ),
                                  ),
                                  if (_currentAttendance!.respondedAt != null) ...[
                                    const Spacer(),
                                    Text(
                                      DateFormat('MM/dd HH:mm').format(_currentAttendance!.respondedAt!),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          // 출석 체크 버튼
                          if (!_isLoading) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _checkAttendance('attending'),
                                    icon: const Icon(Icons.check_circle_outline),
                                    label: const Text('참석'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.green,
                                      side: const BorderSide(color: Colors.green),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () => _checkAttendance('absent'),
                                    icon: const Icon(Icons.cancel_outlined),
                                    label: const Text('불참'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ] else
                            const Center(child: CircularProgressIndicator()),
                        ],
                      ),
                    ),
                  ),
                ] else if (_selectedClass != null && _nextClassDate == null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Center(
                        child: Text(
                          '수업 시간이 설정되지 않은 클래스입니다',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('오류: $error')),
      ),
    );
  }

  /// 날짜 시간 포맷팅 (요일 수동 변환)
  String _formatDateTime(DateTime dateTime) {
    // DateTime.weekday는 1(월요일)부터 7(일요일)까지
    final weekdays = ['월요일', '화요일', '수요일', '목요일', '금요일', '토요일', '일요일'];
    final dayOfWeek = weekdays[dateTime.weekday - 1];
    final formattedDate = DateFormat('yyyy년 MM월 dd일').format(dateTime);
    final formattedTime = DateFormat('HH:mm').format(dateTime);
    return '$formattedDate ($dayOfWeek) $formattedTime';
  }
}

