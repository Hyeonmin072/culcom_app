import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../repository/post_repository.dart';
import '../../class/repository/class_repository.dart';

/// 게시글 작성 화면
class PostCreateScreen extends ConsumerStatefulWidget {
  final String type; // "branch", "class", "level"
  final String? branchId;
  final String? classId;
  final String? level;

  const PostCreateScreen({
    super.key,
    required this.type,
    this.branchId,
    this.classId,
    this.level,
  });

  @override
  ConsumerState<PostCreateScreen> createState() => _PostCreateScreenState();
}

class _PostCreateScreenState extends ConsumerState<PostCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _postRepository = PostRepository();
  final _classRepository = ClassRepository();
  final _imagePicker = ImagePicker();

  List<File> _selectedImages = [];
  bool _isAnonymous = false;
  bool _isUploading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  /// 이미지 선택
  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _imagePicker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages = images.map((xFile) => File(xFile.path)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('이미지 선택 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  /// 카메라로 사진 촬영
  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo != null) {
        setState(() {
          _selectedImages.add(File(photo.path));
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('사진 촬영 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  /// 이미지 선택 옵션 표시
  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('갤러리에서 선택'),
              onTap: () {
                Navigator.pop(context);
                _pickImages();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('카메라로 촬영'),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 이미지 제거
  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  /// 게시글 작성
  Future<void> _submitPost() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final currentUserAsync = ref.read(currentUserProvider);
    final currentUser = currentUserAsync.value;
    if (currentUser == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('로그인이 필요합니다')),
        );
      }
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      await _postRepository.createPost(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        authorId: currentUser.id,
        authorName: currentUser.name,
        isAnonymous: _isAnonymous,
        type: widget.type,
        branchId: widget.branchId,
        classId: widget.classId,
        level: widget.level,
        imageFiles: _selectedImages.isNotEmpty ? _selectedImages : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('게시글이 작성되었습니다')),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = '게시글 작성 중 오류가 발생했습니다';
        
        // 에러 메시지에서 사용자 친화적인 메시지 추출
        final errorString = e.toString();
        if (errorString.contains('Storage가 활성화')) {
          errorMessage = 'Firebase Storage가 활성화되지 않았습니다.\nFirebase Console에서 Storage를 활성화해주세요.';
        } else if (errorString.contains('권한')) {
          errorMessage = '업로드 권한이 없습니다.\nStorage 보안 규칙을 확인해주세요.';
        } else if (errorString.contains('크기가 너무 큽니다')) {
          errorMessage = '이미지 파일 크기가 너무 큽니다.\n10MB 이하의 이미지를 선택해주세요.';
        } else if (errorString.contains('인증')) {
          errorMessage = '로그인이 필요합니다.';
        } else {
          errorMessage = errorString;
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: '확인',
              onPressed: () {},
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  /// 게시판 타입에 따른 표시 이름
  String _getBoardTypeName() {
    switch (widget.type) {
      case 'branch':
        return '지점 게시판';
      case 'class':
        return '클래스 게시판';
      case 'level':
        return '레벨 게시판';
      default:
        return '게시판';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarWithProfile(
        title: '게시글 작성',
        showBackButton: true,
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            // 현재 게시판 정보 표시
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Row(
                children: [
                  Icon(
                    Icons.forum,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getBoardTypeName(),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                  ),
                  if (widget.type == 'class' && widget.classId != null) ...[
                    const SizedBox(width: 8),
                    FutureBuilder(
                      future: _classRepository.getClass(widget.classId!),
                      builder: (context, snapshot) {
                        if (snapshot.hasData && snapshot.data != null) {
                          return Text(
                            '- ${snapshot.data!.name}',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                                ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ],
                  if (widget.type == 'level' && widget.level != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '- ${widget.level}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context).colorScheme.onPrimaryContainer,
                          ),
                    ),
                  ],
                ],
              ),
            ),
            // 입력 폼
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 제목 입력
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: '제목',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '제목을 입력해주세요';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // 내용 입력
              TextFormField(
                controller: _contentController,
                decoration: const InputDecoration(
                  labelText: '내용',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 10,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return '내용을 입력해주세요';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              // 익명 체크박스
              CheckboxListTile(
                title: const Text('익명으로 작성'),
                value: _isAnonymous,
                onChanged: (value) {
                  setState(() {
                    _isAnonymous = value ?? false;
                  });
                },
              ),
              const SizedBox(height: 16),
              // 이미지 선택 버튼
              OutlinedButton.icon(
                onPressed: _showImagePickerOptions,
                icon: const Icon(Icons.add_photo_alternate),
                label: const Text('이미지 추가'),
              ),
              const SizedBox(height: 16),
              // 선택된 이미지 미리보기
              if (_selectedImages.isNotEmpty)
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedImages.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                _selectedImages[index],
                                width: 200,
                                height: 200,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: IconButton(
                                icon: const Icon(Icons.close, color: Colors.white),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.black54,
                                ),
                                onPressed: () => _removeImage(index),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                  ],
                ),
              ),
            ),
            // 하단 작성 버튼
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: _isUploading
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : FilledButton(
                          onPressed: _submitPost,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          child: const Text(
                            '작성',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

