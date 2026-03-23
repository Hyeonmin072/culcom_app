import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../model/class_model.dart';
import '../repository/class_repository.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/repository/user_repository.dart';

/// 클래스 관리 화면 (리더용)
class ClassManageScreen extends ConsumerStatefulWidget {
  const ClassManageScreen({super.key});

  @override
  ConsumerState<ClassManageScreen> createState() => _ClassManageScreenState();
}

class _ClassManageScreenState extends ConsumerState<ClassManageScreen> {
  final ClassRepository _repository = ClassRepository();
  final UserRepository _userRepository = UserRepository();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    if (currentUser == null || !currentUser.isLeader) {
      return Scaffold(
        appBar: AppBarWithProfile(
          title: '클래스 관리',
          showBackButton: false, // 하단 탭에서 접근하므로 뒤로가기 불필요
        ),
        body: const Center(
          child: Text('리더 권한이 필요합니다'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '클래스 관리',
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              _showCreateClassDialog(context, currentUser);
            },
          ),
        ],
      ),
      body: StreamBuilder<List<ClassModel>>(
        stream: _repository.getLeaderClassesStream(currentUser.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('오류: ${snapshot.error}'),
            );
          }

          final classes = snapshot.data ?? [];

          if (classes.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.class_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '생성된 클래스가 없습니다',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '우측 상단 + 버튼을 눌러 클래스를 생성하세요',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: classes.length,
            itemBuilder: (context, index) {
              final classItem = classes[index];
              return _buildClassManageCard(context, classItem);
            },
          );
        },
      ),
    );
  }

  Widget _buildClassManageCard(BuildContext context, ClassModel classItem) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: classItem.imageUrl != null
              ? Image.network(
                  classItem.imageUrl!,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 60,
                      height: 60,
                      color: Theme.of(context).colorScheme.surfaceVariant,
                      child: Icon(
                        Icons.class_,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    );
                  },
                )
              : Container(
                  width: 60,
                  height: 60,
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  child: Icon(
                    Icons.class_,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
        ),
        title: Text(
          classItem.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Chip(
              label: Text(classItem.level),
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(height: 4),
            Text('멤버 ${classItem.memberIds.length}명'),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (classItem.description != null) ...[
                  Text(
                    '설명',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(classItem.description!),
                  const SizedBox(height: 16),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _showEditClassDialog(context, classItem);
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('수정'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          _showApplicationsDialog(context, classItem);
                        },
                        icon: const Icon(Icons.people),
                        label: const Text('신청자 관리'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateClassDialog(BuildContext context, user) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    String? selectedLevel;
    File? selectedImage;
    List<ClassSchedule> schedules = [];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('클래스 생성'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '클래스 이름',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: '레벨',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: '초급', child: Text('초급')),
                      DropdownMenuItem(value: '중급', child: Text('중급')),
                      DropdownMenuItem(value: '고급', child: Text('고급')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        selectedLevel = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: '설명 (선택)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  // 이미지 선택
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final XFile? image = await _imagePicker.pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 85,
                        );
                        if (image != null) {
                          setDialogState(() {
                            selectedImage = File(image.path);
                          });
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('이미지 선택 중 오류: $e')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.add_photo_alternate),
                    label: const Text('이미지 추가'),
                  ),
                  if (selectedImage != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.file(
                        selectedImage!,
                        height: 100,
                        width: 100,
                        fit: BoxFit.cover,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setDialogState(() {
                          selectedImage = null;
                        });
                      },
                      child: const Text('이미지 제거'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // 수업 일정 섹션
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '수업 일정',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          setDialogState(() {
                            schedules.add(ClassSchedule(dayOfWeek: 1, time: '19:00'));
                          });
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('추가'),
                      ),
                    ],
                  ),
                  if (schedules.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        '수업 일정을 추가해주세요',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  else
                    ...schedules.asMap().entries.map((entry) {
                      final index = entry.key;
                      final schedule = entry.value;
                      int? dayOfWeek = schedule.dayOfWeek;
                      final timeController = TextEditingController(text: schedule.time);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: DropdownButtonFormField<int>(
                                      value: dayOfWeek,
                                      decoration: const InputDecoration(
                                        labelText: '요일',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      ),
                                      isExpanded: true,
                                      items: const [
                                        DropdownMenuItem(value: 0, child: Text('일')),
                                        DropdownMenuItem(value: 1, child: Text('월')),
                                        DropdownMenuItem(value: 2, child: Text('화')),
                                        DropdownMenuItem(value: 3, child: Text('수')),
                                        DropdownMenuItem(value: 4, child: Text('목')),
                                        DropdownMenuItem(value: 5, child: Text('금')),
                                        DropdownMenuItem(value: 6, child: Text('토')),
                                      ],
                                      onChanged: (value) {
                                        setDialogState(() {
                                          schedules[index] = ClassSchedule(
                                            dayOfWeek: value ?? 1,
                                            time: schedules[index].time,
                                          );
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: timeController,
                                      decoration: const InputDecoration(
                                        labelText: '시간 (HH:mm)',
                                        hintText: '19:00',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        _TimeInputFormatter(),
                                      ],
                                      onChanged: (value) {
                                        // 포맷터가 처리하므로 여기서는 상태만 업데이트 (리빌드 없이)
                                        final currentSchedule = schedules[index];
                                        schedules[index] = ClassSchedule(
                                          dayOfWeek: currentSchedule.dayOfWeek,
                                          time: value,
                                        );
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, size: 20),
                                    onPressed: () {
                                      setDialogState(() {
                                        schedules.removeAt(index);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () async {
                  if (nameController.text.isEmpty || selectedLevel == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('이름과 레벨을 입력해주세요')),
                    );
                    return;
                  }

                  // 시간 형식 검증
                  for (final schedule in schedules) {
                    final timeRegex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
                    if (!timeRegex.hasMatch(schedule.time)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${_getDayOfWeekName(schedule.dayOfWeek)}의 시간 형식이 올바르지 않습니다 (예: 19:00)')),
                      );
                      return;
                    }
                  }

                  try {
                    await _repository.createClass(
                      name: nameController.text,
                      branchId: user.branchId ?? '',
                      leaderId: user.id,
                      level: selectedLevel!,
                      description: descriptionController.text.isEmpty
                          ? null
                          : descriptionController.text,
                      imageFile: selectedImage,
                      schedules: schedules,
                    );

                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('클래스가 생성되었습니다')),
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
                child: const Text('생성'),
              ),
            ],
          );
        },
      ),
    );
  }

  String _getDayOfWeekName(int dayOfWeek) {
    const days = ['일요일', '월요일', '화요일', '수요일', '목요일', '금요일', '토요일'];
    return days[dayOfWeek];
  }

  void _showEditClassDialog(BuildContext context, ClassModel classItem) {
    final nameController = TextEditingController(text: classItem.name);
    final descriptionController = TextEditingController(text: classItem.description ?? '');
    String? selectedLevel = classItem.level;
    File? newImage;
    bool deleteImage = false;
    List<ClassSchedule> schedules = List.from(classItem.schedules);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('클래스 수정'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: '클래스 이름',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedLevel,
                    decoration: const InputDecoration(
                      labelText: '레벨',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: '초급', child: Text('초급')),
                      DropdownMenuItem(value: '중급', child: Text('중급')),
                      DropdownMenuItem(value: '고급', child: Text('고급')),
                    ],
                    onChanged: (value) {
                      setDialogState(() {
                        selectedLevel = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: '설명',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  // 이미지 섹션
                  const Text(
                    '클래스 이미지',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (classItem.imageUrl != null && !deleteImage && newImage == null)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(
                            imageUrl: classItem.imageUrl!,
                            height: 100,
                            width: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              setDialogState(() {
                                deleteImage = true;
                              });
                            },
                          ),
                        ),
                      ],
                    )
                  else if (newImage != null)
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            newImage!,
                            height: 100,
                            width: 100,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () {
                              setDialogState(() {
                                newImage = null;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                  if ((classItem.imageUrl == null || deleteImage) && newImage == null)
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final XFile? image = await _imagePicker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 85,
                          );
                          if (image != null) {
                            setDialogState(() {
                              newImage = File(image.path);
                              deleteImage = false;
                            });
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('이미지 선택 중 오류: $e')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.add_photo_alternate),
                      label: const Text('이미지 추가'),
                    ),
                  const SizedBox(height: 16),
                  // 수업 일정 섹션
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '수업 일정',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          setDialogState(() {
                            schedules.add(ClassSchedule(dayOfWeek: 1, time: '19:00'));
                          });
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('추가'),
                      ),
                    ],
                  ),
                  if (schedules.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Text(
                        '수업 일정을 추가해주세요',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  else
                    ...schedules.asMap().entries.map((entry) {
                      final index = entry.key;
                      final schedule = entry.value;
                      int? dayOfWeek = schedule.dayOfWeek;
                      final timeController = TextEditingController(text: schedule.time);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: DropdownButtonFormField<int>(
                                      value: dayOfWeek,
                                      decoration: const InputDecoration(
                                        labelText: '요일',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      ),
                                      isExpanded: true,
                                      items: const [
                                        DropdownMenuItem(value: 0, child: Text('일')),
                                        DropdownMenuItem(value: 1, child: Text('월')),
                                        DropdownMenuItem(value: 2, child: Text('화')),
                                        DropdownMenuItem(value: 3, child: Text('수')),
                                        DropdownMenuItem(value: 4, child: Text('목')),
                                        DropdownMenuItem(value: 5, child: Text('금')),
                                        DropdownMenuItem(value: 6, child: Text('토')),
                                      ],
                                      onChanged: (value) {
                                        setDialogState(() {
                                          schedules[index] = ClassSchedule(
                                            dayOfWeek: value ?? 1,
                                            time: schedules[index].time,
                                          );
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: TextField(
                                      controller: timeController,
                                      decoration: const InputDecoration(
                                        labelText: '시간 (HH:mm)',
                                        hintText: '19:00',
                                        border: OutlineInputBorder(),
                                        isDense: true,
                                      ),
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        _TimeInputFormatter(),
                                      ],
                                      onChanged: (value) {
                                        // 포맷터가 처리하므로 여기서는 상태만 업데이트 (리빌드 없이)
                                        final currentSchedule = schedules[index];
                                        schedules[index] = ClassSchedule(
                                          dayOfWeek: currentSchedule.dayOfWeek,
                                          time: value,
                                        );
                                      },
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, size: 20),
                                    onPressed: () {
                                      setDialogState(() {
                                        schedules.removeAt(index);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () async {
                  if (nameController.text.isEmpty || selectedLevel == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('이름과 레벨을 입력해주세요')),
                    );
                    return;
                  }

                  // 시간 형식 검증
                  for (final schedule in schedules) {
                    final timeRegex = RegExp(r'^([0-1]?[0-9]|2[0-3]):[0-5][0-9]$');
                    if (!timeRegex.hasMatch(schedule.time)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${_getDayOfWeekName(schedule.dayOfWeek)}의 시간 형식이 올바르지 않습니다 (예: 19:00)')),
                      );
                      return;
                    }
                  }

                  try {
                    final updatedClass = ClassModel(
                      id: classItem.id,
                      name: nameController.text,
                      branchId: classItem.branchId,
                      leaderId: classItem.leaderId,
                      level: selectedLevel!,
                      description: descriptionController.text.isEmpty
                          ? null
                          : descriptionController.text,
                      imageUrl: classItem.imageUrl,
                      memberIds: classItem.memberIds,
                      schedules: schedules,
                      createdAt: classItem.createdAt,
                    );

                    await _repository.updateClass(
                      classModel: updatedClass,
                      newImageFile: newImage != null ? newImage! : null,
                      deleteImage: deleteImage,
                    );

                    if (context.mounted) {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('클래스가 수정되었습니다')),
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
                child: const Text('저장'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showApplicationsDialog(BuildContext context, ClassModel classItem) {
    showDialog(
      context: context,
      builder: (context) => FutureBuilder<List<Map<String, dynamic>>>(
        future: _repository.getClassApplications(classItem.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AlertDialog(
              content: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return AlertDialog(
              title: const Text('오류'),
              content: Text(snapshot.error.toString()),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('확인'),
                ),
              ],
            );
          }

          final applications = snapshot.data ?? [];

          if (applications.isEmpty) {
            return AlertDialog(
              title: const Text('신청자 관리'),
              content: const Text('대기 중인 신청이 없습니다'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('확인'),
                ),
              ],
            );
          }

          return AlertDialog(
            title: const Text('신청자 관리'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: applications.length,
                itemBuilder: (context, index) {
                  final app = applications[index];
                  final userId = app['userId'] as String;
                  final createdAt = app['createdAt'];
                  
                  // 날짜 포맷팅 함수
                  String formatDate(dynamic date) {
                    if (date == null) return '날짜 없음';
                    DateTime dateTime;
                    if (date is Timestamp) {
                      dateTime = date.toDate();
                    } else if (date is DateTime) {
                      dateTime = date;
                    } else {
                      return '날짜 없음';
                    }
                    return DateFormat('yyyy MM dd').format(dateTime);
                  }
                  
                  return FutureBuilder(
                    future: _userRepository.getUser(userId),
                    builder: (context, userSnapshot) {
                      final userName = userSnapshot.data?.name ?? '알 수 없는 사용자';
                      final userEmail = userSnapshot.data?.email ?? '';
                      
                      return ListTile(
                        title: Text(userName),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (userEmail.isNotEmpty) Text(userEmail),
                            const SizedBox(height: 4),
                            Text('신청일: ${formatDate(createdAt)}'),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.check, color: Colors.green),
                              onPressed: () async {
                                try {
                                  await _repository.acceptApplication(
                                    applicationId: app['applicationId'] as String,
                                    classId: classItem.id,
                                    userId: app['userId'] as String,
                                  );
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('신청이 수락되었습니다')),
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
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.red),
                              onPressed: () async {
                                try {
                                  await _repository.rejectApplication(
                                    app['applicationId'] as String,
                                  );
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('신청이 거절되었습니다')),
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
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('닫기'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// 시간 입력 포맷터 (자동으로 콜론 추가)
class _TimeInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // 새 값에서 숫자만 추출 (FilteringTextInputFormatter.digitsOnly가 이미 적용됨)
    final newDigits = newValue.text;
    
    // 숫자가 없으면 빈 문자열 반환
    if (newDigits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }
    
    // 최대 4자리까지만 허용
    final limitedDigits = newDigits.length > 4 ? newDigits.substring(0, 4) : newDigits;
    
    // 시간 형식으로 변환 (HH:mm)
    String formatted = '';
    if (limitedDigits.length <= 2) {
      formatted = limitedDigits;
    } else {
      formatted = '${limitedDigits.substring(0, 2)}:${limitedDigits.substring(2)}';
    }
    
    // 커서 위치 계산 - 항상 끝에 배치
    int cursorPosition = formatted.length;
    
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorPosition),
    );
  }
}

