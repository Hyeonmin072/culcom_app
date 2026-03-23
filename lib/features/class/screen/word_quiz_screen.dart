import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/model/user_model.dart';
import '../model/class_model.dart';
import '../repository/class_repository.dart';
import '../model/word_model.dart';
import '../repository/word_repository.dart';

/// 단어 퀴즈 화면
class WordQuizScreen extends ConsumerStatefulWidget {
  const WordQuizScreen({super.key});

  @override
  ConsumerState<WordQuizScreen> createState() => _WordQuizScreenState();
}

class _WordQuizScreenState extends ConsumerState<WordQuizScreen> {
  final WordRepository _wordRepository = WordRepository();
  final ClassRepository _classRepository = ClassRepository();

  ClassModel? _selectedClass;
  String? _selectedClassId; // ID로 저장하여 비교 문제 해결
  List<WordModel> _words = [];
  WordModel? _currentWord;
  final TextEditingController _answerController = TextEditingController();
  int _correctCount = 0;
  int _totalCount = 0;
  bool _isLoading = true;
  bool _showAnswer = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _answerController.dispose();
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
              title: '단어 퀴즈',
              showBackButton: false,
            ),
            body: const Center(child: Text('로그인이 필요합니다')),
          );
        }

        return Scaffold(
          appBar: AppBarWithProfile(
            title: '단어 퀴즈',
            showBackButton: false,
          ),
          body: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildScoreCard(
                      context,
                      '정답',
                      _correctCount.toString(),
                      Icons.check_circle,
                      Colors.green,
                    ),
                    _buildScoreCard(
                      context,
                      '오답',
                      (_totalCount - _correctCount).toString(),
                      Icons.cancel,
                      Colors.red,
                    ),
                    _buildScoreCard(
                      context,
                      '정답률',
                      _totalCount > 0
                          ? '${((_correctCount / _totalCount) * 100).toStringAsFixed(1)}%'
                          : '0%',
                      Icons.trending_up,
                      Colors.blue,
                    ),
                  ],
                ),
              ),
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

                      final classes = snapshot.data ?? [];

                      if (classes.isEmpty) {
                        return const Center(
                          child: Text('참여 중인 클래스가 없습니다'),
                        );
                      }

                      // _selectedClassId로 클래스 찾기 (items 리스트에서 직접 찾은 객체 사용)
                      ClassModel? validSelectedClass;
                      if (_selectedClassId != null && classes.isNotEmpty) {
                        try {
                          validSelectedClass = classes.firstWhere(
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
                        items: classes.map((cls) {
                          return DropdownMenuItem<ClassModel>(
                            value: cls,
                            child: Text(cls.name),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedClass = value;
                            _selectedClassId = value?.id;
                            _correctCount = 0;
                            _totalCount = 0;
                            if (value != null) {
                              _loadWords(value);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _selectedClass == null
                        ? const Center(child: Text('클래스를 선택해주세요'))
                        : _buildQuizContent(context, user),
              ),
            ],
          ),
        );
      },
      loading: () => Scaffold(
        appBar: const AppBarWithProfile(
          title: '단어 퀴즈',
          showBackButton: false,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: const AppBarWithProfile(
          title: '단어 퀴즈',
          showBackButton: false,
        ),
        body: Center(child: Text('오류: $error')),
      ),
    );
  }

  Widget _buildScoreCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
        ),
      ],
    );
  }

  Widget _buildQuizContent(BuildContext context, UserModel user) {
    if (_currentWord == null) {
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
              '단어가 없습니다\n리더가 단어를 추가하면 퀴즈를 풀 수 있습니다',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final userAnswer = _answerController.text.trim();
    final correctAnswer = _currentWord!.meaning.trim();
    final isCorrect = _showAnswer && 
        (userAnswer.toLowerCase() == correctAnswer.toLowerCase() ||
         userAnswer == correctAnswer);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: _showAnswer
                ? (isCorrect ? Colors.green.shade50 : Colors.red.shade50)
                : Theme.of(context).colorScheme.surface,
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(
                    Icons.quiz,
                    size: 48,
                    color: _showAnswer
                        ? (isCorrect ? Colors.green : Colors.red)
                        : Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    _currentWord!.word,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (_showAnswer) ...[
                    Text(
                      isCorrect ? '정답입니다! 🎉' : '오답입니다',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isCorrect ? Colors.green : Colors.red,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '정답:',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      correctAnswer,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                      textAlign: TextAlign.center,
                    ),
                    if (_currentWord!.example != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        '예문:',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _currentWord!.example!,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontStyle: FontStyle.italic,
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ] else
                    Text(
                      '이 단어의 의미를 입력해주세요',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (!_showAnswer) ...[
            TextField(
              controller: _answerController,
              decoration: InputDecoration(
                labelText: '의미 입력',
                hintText: '단어의 의미를 입력하세요',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submitAnswer(),
              style: const TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _submitAnswer,
              icon: const Icon(Icons.check),
              label: const Text('정답 확인'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ] else
            FilledButton.icon(
              onPressed: _nextWord,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('다음 단어'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _loadWords(ClassModel classModel) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final words = await _wordRepository.getWords(classModel.id);
      setState(() {
        _words = words;
        _isLoading = false;
        _nextWord();
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _nextWord() {
    if (_words.isEmpty) return;

    final random = Random();
    final randomIndex = random.nextInt(_words.length);
    final word = _words[randomIndex];

    setState(() {
      _currentWord = word;
      _answerController.clear();
      _showAnswer = false;
    });
  }

  void _submitAnswer() {
    if (_currentWord == null || _answerController.text.trim().isEmpty) {
      return;
    }

    final userAnswer = _answerController.text.trim();
    final correctAnswer = _currentWord!.meaning.trim();
    final isCorrect = userAnswer.toLowerCase() == correctAnswer.toLowerCase() ||
        userAnswer == correctAnswer;

    setState(() {
      _showAnswer = true;
      _totalCount++;

      if (isCorrect) {
        _correctCount++;
      }
    });
  }
}
