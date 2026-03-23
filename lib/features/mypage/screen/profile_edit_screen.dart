import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/repository/user_repository.dart';

/// 프로필 수정 화면
class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _bioController = TextEditingController();
  final _userRepository = UserRepository();
  final _imagePicker = ImagePicker();

  File? _selectedImage;
  String? _currentProfileImageUrl;
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _loadCurrentProfile();
  }

  void _loadCurrentProfile() {
    final currentUser = ref.read(currentUserProvider).value;
    if (currentUser != null) {
      _currentProfileImageUrl = currentUser.profileImageUrl;
      _bioController.text = currentUser.bio ?? '';
    }
  }

  @override
  void dispose() {
    _bioController.dispose();
    super.dispose();
  }

  /// 이미지 선택
  Future<void> _pickImage() async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1024,
      );
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
        });
      }
    } catch (e) {
      _showSnackBar('이미지 선택 중 오류가 발생했습니다: $e');
    }
  }

  /// 카메라로 사진 촬영
  Future<void> _takePhoto() async {
    try {
      final XFile? photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
        maxWidth: 1024,
      );
      if (photo != null) {
        setState(() {
          _selectedImage = File(photo.path);
        });
      }
    } catch (e) {
      _showSnackBar('사진 촬영 중 오류가 발생했습니다: $e');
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
                _pickImage();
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
            if (_currentProfileImageUrl != null || _selectedImage != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('프로필 사진 삭제', style: TextStyle(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _selectedImage = null;
                    _currentProfileImageUrl = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  /// 프로필 저장
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final currentUser = ref.read(currentUserProvider).value;
    if (currentUser == null) {
      _showSnackBar('로그인이 필요합니다');
      return;
    }

    setState(() {
      _isUploading = true;
    });

    try {
      String? profileImageUrl = _currentProfileImageUrl;

      // 새 이미지가 선택된 경우 업로드
      if (_selectedImage != null) {
        profileImageUrl = await _userRepository.uploadProfileImage(
          _selectedImage!,
          currentUser.id,
        );
      }

      // 프로필 업데이트
      await _userRepository.updateProfile(
        userId: currentUser.id,
        profileImageUrl: profileImageUrl,
        bio: _bioController.text.trim().isEmpty ? null : _bioController.text.trim(),
      );

      // 사용자 정보 새로고침
      ref.invalidate(currentUserProvider);

      _showSnackBar('프로필이 저장되었습니다');
      if (mounted) {
        context.pop();
      }
    } catch (e) {
      _showSnackBar('프로필 저장 중 오류가 발생했습니다: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  void _showSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBarWithProfile(
        title: '프로필 수정',
        showBackButton: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              // 프로필 사진
              GestureDetector(
                onTap: _showImagePickerOptions,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      backgroundImage: _selectedImage != null
                          ? FileImage(_selectedImage!)
                          : (_currentProfileImageUrl != null
                              ? CachedNetworkImageProvider(_currentProfileImageUrl!)
                              : null),
                      child: _selectedImage == null && _currentProfileImageUrl == null
                          ? Icon(
                              Icons.person,
                              size: 60,
                              color: Theme.of(context).colorScheme.onPrimaryContainer,
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _showImagePickerOptions,
                child: const Text('프로필 사진 변경'),
              ),
              const SizedBox(height: 32),
              // 자기 소개
              TextFormField(
                controller: _bioController,
                decoration: InputDecoration(
                  labelText: '자기 소개',
                  hintText: '자기 소개를 입력하세요',
                  border: const OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 5,
                minLines: 3,
                maxLength: 200,
                validator: (value) {
                  if (value != null && value.length > 200) {
                    return '자기 소개는 200자 이하로 입력해주세요.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),
              // 저장 버튼
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isUploading ? null : _saveProfile,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _isUploading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          '저장',
                          style: TextStyle(fontSize: 18),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

