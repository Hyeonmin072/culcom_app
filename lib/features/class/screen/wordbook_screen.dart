import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/utils/permission_helper.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/model/user_model.dart';
import '../model/class_model.dart';
import '../repository/class_repository.dart';
import '../model/word_model.dart';
import '../repository/word_repository.dart';

/// 단어장 화면
class WordbookScreen extends ConsumerStatefulWidget {
  const WordbookScreen({super.key});

  @override
  ConsumerState<WordbookScreen> createState() => _WordbookScreenState();
}

class _WordbookScreenState extends ConsumerState<WordbookScreen> {
  final WordRepository _wordRepository = WordRepository();
  final ClassRepository _classRepository = ClassRepository();
  final TextEditingController _wordController = TextEditingController();
  final TextEditingController _meaningController = TextEditingController();
  final TextEditingController _exampleController = TextEditingController();

  ClassModel? _selectedClass;
  String? _selectedClassId; // ID로 저장하여 비교 문제 해결

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _wordController.dispose();
    _meaningController.dispose();
    _exampleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);

    return currentUserAsync.when(
      data: (user) {
        if (user == null) {
          return Scaffold(
            appBar: const AppBarWithProfile(
              title: '단어장',
              showBackButton: false,
            ),
            body: const Center(child: Text('로그인이 필요합니다')),
          );
        }

        return Scaffold(
          appBar: AppBarWithProfile(
            title: '단어장',
            showBackButton: false,
            actions: [
              // 리더인 경우 단어 추가 버튼
              if (_selectedClass != null &&
                  PermissionHelper.instance.canManageWordbook(user: user, classModel: _selectedClass!))
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => _showAddWordDialog(context, user),
                ),
            ],
          ),
          body: Column(
            children: [
              // 클래스 선택
              Card(
                margin: const EdgeInsets.all(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: StreamBuilder<List<ClassModel>>(
                    stream: _classRepository.getUserClassesStream(user.id),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final memberClasses = snapshot.data ?? [];

                      // 리더인 경우 리더로 있는 클래스도 추가
                      if (user.isLeader) {
                        return StreamBuilder<List<ClassModel>>(
                          stream: _classRepository.getLeaderClassesStream(user.id),
                          builder: (context, leaderSnapshot) {
                            if (leaderSnapshot.connectionState == ConnectionState.waiting) {
                              return const Center(child: CircularProgressIndicator());
                            }

                            final leaderClasses = leaderSnapshot.data ?? [];

                            // 멤버 클래스와 리더 클래스를 합치고 중복 제거
                            final allClasses = <ClassModel>[
                              ...memberClasses,
                              ...leaderClasses,
                            ];
                            final uniqueClasses = <String, ClassModel>{
                              for (var cls in allClasses) cls.id: cls
                            }.values.toList();

                            if (uniqueClasses.isEmpty) {
                              return const Center(
                                child: Text('참여 중인 클래스가 없습니다'),
                              );
                            }

                            // _selectedClassId로 클래스 찾기 (items 리스트에서 직접 찾은 객체 사용)
                            ClassModel? validSelectedClass;
                            if (_selectedClassId != null && uniqueClasses.isNotEmpty) {
                              try {
                                validSelectedClass = uniqueClasses.firstWhere(
                                  (cls) => cls.id == _selectedClassId,
                                );
                                // firstWhere로 찾은 객체는 items 리스트에 있는 객체이므로 안전
                                _selectedClass = validSelectedClass;
                              } catch (e) {
                                // ID에 해당하는 클래스가 없으면 null
                                validSelectedClass = null;
                                _selectedClassId = null;
                                _selectedClass = null;
                              }
                            } else {
                              validSelectedClass = null;
                            }

                            return DropdownButtonFormField<ClassModel>(
                              value: validSelectedClass,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: '클래스 선택',
                                border: OutlineInputBorder(),
                              ),
                              items: uniqueClasses.map((cls) {
                                return DropdownMenuItem<ClassModel>(
                                  value: cls,
                                  child: Text(cls.name),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  _selectedClass = value;
                                  _selectedClassId = value?.id;
                                });
                              },
                            );
                          },
                        );
                      }

                      if (memberClasses.isEmpty) {
                        return const Center(
                          child: Text('참여 중인 클래스가 없습니다'),
                        );
                      }

                      // _selectedClassId로 클래스 찾기 (items 리스트에서 직접 찾은 객체 사용)
                      ClassModel? validSelectedClass;
                      if (_selectedClassId != null && memberClasses.isNotEmpty) {
                        try {
                          validSelectedClass = memberClasses.firstWhere(
                            (cls) => cls.id == _selectedClassId,
                          );
                          // firstWhere로 찾은 객체는 items 리스트에 있는 객체이므로 안전
                          _selectedClass = validSelectedClass;
                        } catch (e) {
                          // ID에 해당하는 클래스가 없으면 null
                          validSelectedClass = null;
                          _selectedClassId = null;
                          _selectedClass = null;
                        }
                      } else {
                        validSelectedClass = null;
                      }

                      return DropdownButtonFormField<ClassModel>(
                        value: validSelectedClass,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: '클래스 선택',
                          border: OutlineInputBorder(),
                        ),
                        items: memberClasses.map((cls) {
                          return DropdownMenuItem<ClassModel>(
                            value: cls,
                            child: Text(cls.name),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedClass = value;
                            _selectedClassId = value?.id;
                          });
                        },
                      );
                    },
                  ),
                ),
              ),
              // 단어 목록
              Expanded(
                child: _selectedClass == null
                    ? const Center(
                        child: Text('클래스를 선택해주세요'),
                      )
                    : _buildWordList(context, user),
              ),
            ],
          ),
        );
      },
      loading: () => Scaffold(
        appBar: const AppBarWithProfile(
          title: '단어장',
          showBackButton: false,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: const AppBarWithProfile(
          title: '단어장',
          showBackButton: false,
        ),
        body: Center(child: Text('오류: $error')),
      ),
    );
  }

  Widget _buildWordList(BuildContext context, UserModel user) {
    if (_selectedClass == null) return const SizedBox.shrink();

    return StreamBuilder<List<WordModel>>(
      stream: _wordRepository.getWordsStream(_selectedClass!.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('오류: ${snapshot.error}'),
          );
        }

        final words = snapshot.data ?? [];

        if (words.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.book_outlined,
                  size: 64,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  PermissionHelper.instance.canManageWordbook(
                        user: user,
                        classModel: _selectedClass!,
                      )
                      ? '아직 단어가 없습니다\n+ 버튼을 눌러 단어를 추가해주세요'
                      : '아직 단어가 없습니다\n리더가 단어를 추가하면 여기에 표시됩니다',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: words.length,
          itemBuilder: (context, index) {
            final word = words[index];
            return _buildWordCard(context, word, user);
          },
        );
      },
    );
  }

  Widget _buildWordCard(BuildContext context, WordModel word, UserModel user) {
    final canManage = PermissionHelper.instance.canManageWordbook(
          user: user,
          classModel: _selectedClass!,
        );

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(
          word.word,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              word.meaning,
              style: const TextStyle(fontSize: 16),
            ),
            if (word.example != null) ...[
              const SizedBox(height: 4),
              Text(
                '예문: ${word.example}',
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ],
        ),
        // 리더인 경우 삭제 버튼 표시
        trailing: canManage
            ? IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => _showDeleteConfirmDialog(context, word),
              )
            : null,
      ),
    );
  }

  /// 단어 추가 다이얼로그
  void _showAddWordDialog(BuildContext context, UserModel user) {
    _wordController.clear();
    _meaningController.clear();
    _exampleController.clear();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('단어 추가'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _wordController,
                    decoration: const InputDecoration(
                      labelText: '단어 (일본어/한글)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _meaningController,
                    decoration: const InputDecoration(
                      labelText: '의미 (일본어/한글)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _exampleController,
                    decoration: const InputDecoration(
                      labelText: '예문 (선택사항)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('취소'),
              ),
              FilledButton(
                onPressed: () => _submitWord(context),
                child: const Text('추가'),
              ),
            ],
          );
        },
      ),
    );
  }

  /// 단어 제출
  Future<void> _submitWord(BuildContext context) async {
    final currentUserAsync = ref.read(currentUserProvider);
    final user = currentUserAsync.value;
    
    if (_wordController.text.trim().isEmpty ||
        _meaningController.text.trim().isEmpty ||
        _selectedClass == null ||
        user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('단어와 의미를 입력해주세요')),
      );
      return;
    }

    try {
      await _wordRepository.createWord(
        classId: _selectedClass!.id,
        leaderId: _selectedClass!.leaderId,
        word: _wordController.text.trim(),
        meaning: _meaningController.text.trim(),
        example: _exampleController.text.trim().isEmpty
            ? null
            : _exampleController.text.trim(),
      );

      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('단어가 추가되었습니다')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('단어 추가 실패: $e')),
        );
      }
    }
  }

  /// 단어 삭제 확인 다이얼로그
  void _showDeleteConfirmDialog(BuildContext context, WordModel word) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('단어 삭제'),
        content: Text('정말 "${word.word}" 단어를 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deleteWord(context, word.id);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  /// 단어 삭제
  Future<void> _deleteWord(BuildContext context, String wordId) async {
    try {
      await _wordRepository.deleteWord(wordId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('단어가 삭제되었습니다')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('단어 삭제 실패: $e')),
        );
      }
    }
  }
}
