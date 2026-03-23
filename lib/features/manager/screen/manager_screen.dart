import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../class/repository/class_repository.dart';
import '../../class/repository/attendance_repository.dart';
import '../../class/model/class_model.dart';
import '../../class/model/attendance_model.dart';
import '../../auth/repository/user_repository.dart';
import '../../auth/model/user_model.dart';

/// 매니저 관리 화면
class ManagerScreen extends ConsumerStatefulWidget {
  const ManagerScreen({super.key});

  @override
  ConsumerState<ManagerScreen> createState() => _ManagerScreenState();
}

class _ManagerScreenState extends ConsumerState<ManagerScreen> with SingleTickerProviderStateMixin {
  final _classRepository = ClassRepository();
  final _attendanceRepository = AttendanceRepository();
  final _userRepository = UserRepository();
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String? _selectedClassId;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    // 매니저 권한 체크
    if (currentUser == null || (!currentUser.isManager && !currentUser.isAdmin)) {
      return Scaffold(
        appBar: AppBarWithProfile(
          title: '관리',
          showBackButton: false,
        ),
        body: const Center(
          child: Text('매니저 권한이 필요합니다'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '관리',
        showBackButton: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: '출석 현황'),
              Tab(text: '클래스 관리'),
              Tab(text: '멤버 관리'),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 출석 현황 탭
          _buildAttendanceStatusTab(currentUser),
          // 클래스 관리 탭
          _buildClassManagementTab(currentUser),
          // 멤버 관리 탭
          _buildMemberManagementTab(currentUser),
        ],
      ),
    );
  }

  /// 출석 현황 탭
  Widget _buildAttendanceStatusTab(UserModel currentUser) {
    return Column(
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
                  stream: _classRepository.getClassesStream(branchId: currentUser.branchId),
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
                                      ? CachedNetworkImageProvider(user!.profileImageUrl!)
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
      return StreamBuilder<List<ClassModel>>(
        stream: _classRepository.getClassesStream(branchId: currentUser.branchId),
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
                            Text(
                              classModel.name,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text('멤버 수: ${classModel.memberIds.length}명'),
                      ],
                    ),
                  ),
                ),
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

  /// 상태 칩
  Widget _buildStatusChip(String? status) {
    if (status == null) {
      return Chip(
        label: const Text('미응답'),
        backgroundColor: Colors.grey.shade300,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      );
    } else if (status == 'attending') {
      return Chip(
        label: const Text('참석'),
        backgroundColor: Colors.green.shade100,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      );
    } else {
      return Chip(
        label: const Text('불참'),
        backgroundColor: Colors.red.shade100,
        padding: EdgeInsets.zero,
        visualDensity: VisualDensity.compact,
      );
    }
  }

  /// 클래스 관리 탭
  Widget _buildClassManagementTab(UserModel currentUser) {
    return StreamBuilder<List<ClassModel>>(
      stream: _classRepository.getClassesStream(branchId: currentUser.branchId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('오류: ${snapshot.error}'));
        }

        final classes = snapshot.data ?? [];

        if (classes.isEmpty) {
          return const Center(
            child: Text('등록된 클래스가 없습니다'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: classes.length,
          itemBuilder: (context, index) {
            final classItem = classes[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(classItem.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text('레벨: ${classItem.level}'),
                    if (classItem.schedules.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      ...classItem.schedules.map((schedule) {
                        final weekdays = ['일', '월', '화', '수', '목', '금', '토'];
                        return Text('${weekdays[schedule.dayOfWeek]} ${schedule.time}');
                      }),
                    ],
                    const SizedBox(height: 4),
                    Text('멤버 수: ${classItem.memberIds.length}명'),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.arrow_forward_ios, size: 16),
                  onPressed: () {
                    context.push(
                      AppRouter.classDetailPath,
                      extra: {'classId': classItem.id},
                    );
                  },
                ),
                onTap: () {
                  context.push(
                    AppRouter.classDetailPath,
                    extra: {'classId': classItem.id},
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  /// 멤버 관리 탭
  Widget _buildMemberManagementTab(UserModel currentUser) {
    return StreamBuilder<List<UserModel>>(
      stream: _userRepository.getAllUsersStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('오류: ${snapshot.error}'));
        }

        final allUsers = snapshot.data ?? [];
        
        // 매니저의 지점에 속한 사용자만 필터링
        final users = currentUser.branchId != null
            ? allUsers.where((u) => u.branchId == currentUser.branchId).toList()
            : allUsers;

        if (users.isEmpty) {
          return const Center(
            child: Text('등록된 멤버가 없습니다'),
          );
        }

        // 역할별로 그룹화
        final admins = users.where((u) => u.isAdmin).toList();
        final managers = users.where((u) => u.isManager).toList();
        final leaders = users.where((u) => u.isLeader).toList();
        final members = users.where((u) => u.isMember).toList();

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (admins.isNotEmpty) ...[
              _buildRoleSection('관리자', admins),
              const SizedBox(height: 16),
            ],
            if (managers.isNotEmpty) ...[
              _buildRoleSection('매니저', managers),
              const SizedBox(height: 16),
            ],
            if (leaders.isNotEmpty) ...[
              _buildRoleSection('리더', leaders),
              const SizedBox(height: 16),
            ],
            if (members.isNotEmpty) ...[
              _buildRoleSection('멤버', members),
            ],
          ],
        );
      },
    );
  }

  /// 역할별 섹션
  Widget _buildRoleSection(String roleName, List<UserModel> users) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          roleName,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 8),
        ...users.map((user) {
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                backgroundImage: user.profileImageUrl != null
                    ? NetworkImage(user.profileImageUrl!)
                    : null,
                child: user.profileImageUrl == null
                    ? Icon(
                        Icons.person,
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      )
                    : null,
              ),
              title: Text(user.name),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.email),
                  if (user.level.isNotEmpty) Text('레벨: ${user.level}'),
                ],
              ),
              trailing: Chip(
                label: Text(roleName),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
            ),
          );
        }),
      ],
    );
  }
}

