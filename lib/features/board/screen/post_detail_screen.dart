import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/repository/user_repository.dart';
import '../repository/post_repository.dart';
import '../repository/comment_repository.dart';
import '../model/post_model.dart';
import '../model/comment_model.dart';
import '../../auth/model/user_model.dart';

/// 게시글 상세 화면
class PostDetailScreen extends ConsumerStatefulWidget {
  final String postId;

  const PostDetailScreen({
    super.key,
    required this.postId,
  });

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _postRepository = PostRepository();
  final _commentRepository = CommentRepository();
  final _userRepository = UserRepository();
  final _commentController = TextEditingController();
  bool _isAnonymousComment = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);
    final currentUser = currentUserAsync.value;

    return Scaffold(
      appBar: AppBarWithProfile(
        title: '게시글',
        showBackButton: true,
      ),
      body: FutureBuilder<PostModel?>(
        future: _postRepository.getPost(widget.postId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '게시글을 불러오는 중 오류가 발생했습니다',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => context.pop(),
                    child: const Text('돌아가기'),
                  ),
                ],
              ),
            );
          }

          final post = snapshot.data;
          if (post == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.article_outlined,
                    size: 64,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '게시글을 찾을 수 없습니다',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => context.pop(),
                    child: const Text('돌아가기'),
                  ),
                ],
              ),
            );
          }

          return _buildPostContent(context, post, currentUser);
        },
      ),
    );
  }

  Widget _buildPostContent(BuildContext context, PostModel post, UserModel? currentUser) {
    final dateFormat = DateFormat('yyyy년 MM월 dd일 HH:mm');
    final isUpdated = post.createdAt != post.updatedAt;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 제목
          Row(
            children: [
              Expanded(
                child: Text(
                  post.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              if (post.isAnonymous)
                Chip(
                  label: const Text('익명'),
                  labelStyle: const TextStyle(fontSize: 12),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
            ],
          ),
          const SizedBox(height: 16),
          // 작성자 정보 및 날짜
          FutureBuilder(
            future: _userRepository.getUser(post.authorId),
            builder: (context, userSnapshot) {
              final authorName = post.isAnonymous
                  ? '익명'
                  : (userSnapshot.data?.name ?? post.authorName ?? '알 수 없음');

              final author = userSnapshot.data;
              final authorProfileImageUrl = post.isAnonymous ? null : author?.profileImageUrl;

              return Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    backgroundImage: authorProfileImageUrl != null
                        ? CachedNetworkImageProvider(authorProfileImageUrl)
                        : null,
                    child: authorProfileImageUrl == null
                        ? Text(
                            authorName.isNotEmpty ? authorName[0] : '?',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimaryContainer,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authorName,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        Text(
                          dateFormat.format(post.createdAt) +
                              (isUpdated ? ' (수정됨)' : ''),
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const Divider(height: 32),
          // 내용
          Text(
            post.content,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          // 이미지 갤러리
          if (post.imageUrls.isNotEmpty) ...[
            const SizedBox(height: 24),
            _buildImageGallery(context, post.imageUrls),
          ],
          const SizedBox(height: 32),
          // 추천/비추천 버튼 (중앙 정렬, 크게)
          Center(
            child: _buildLikeDislikeButtons(context, post, currentUser),
          ),
          // 게시글 수정/삭제 버튼 (추천/비추천 아래, 우측 정렬, 작게)
          if (currentUser != null && post.authorId == currentUser.id) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    tooltip: '수정',
                    onPressed: () {
                      context.push(
                        AppRouter.postEditPath,
                        extra: {'postId': post.id},
                      );
                    },
                    style: IconButton.styleFrom(
                      padding: const EdgeInsets.all(8),
                      minimumSize: const Size(32, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18),
                    tooltip: '삭제',
                    onPressed: () => _showDeleteDialog(context, post),
                    style: IconButton.styleFrom(
                      padding: const EdgeInsets.all(8),
                      minimumSize: const Size(32, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          // 댓글 섹션
          _buildCommentsSection(context, post, currentUser),
        ],
      ),
    );
  }

  Widget _buildImageGallery(BuildContext context, List<String> imageUrls) {
    if (imageUrls.isEmpty) {
      return const SizedBox.shrink();
    }

    if (imageUrls.length == 1) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GestureDetector(
          onTap: () => _showImageFullScreen(context, imageUrls[0], 0, imageUrls),
          child: CachedNetworkImage(
            imageUrl: imageUrls[0],
            width: double.infinity,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              height: 200,
              color: Colors.grey[200],
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              height: 200,
              color: Colors.grey[300],
              child: const Center(
                child: Icon(Icons.broken_image, size: 48),
              ),
            ),
          ),
        ),
      );
    }

    // 여러 이미지인 경우 그리드로 표시
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: imageUrls.length,
      itemBuilder: (context, index) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: GestureDetector(
            onTap: () => _showImageFullScreen(context, imageUrls[index], index, imageUrls),
            child: CachedNetworkImage(
              imageUrl: imageUrls[index],
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                color: Colors.grey[200],
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.grey[300],
                child: const Center(
                  child: Icon(Icons.broken_image),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showImageFullScreen(
    BuildContext context,
    String imageUrl,
    int initialIndex,
    List<String> imageUrls,
  ) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            PageView.builder(
              itemCount: imageUrls.length,
              controller: PageController(initialPage: initialIndex),
              itemBuilder: (context, index) {
                return InteractiveViewer(
                  child: CachedNetworkImage(
                    imageUrl: imageUrls[index],
                    fit: BoxFit.contain,
                    placeholder: (context, url) => const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                    errorWidget: (context, url, error) => const Center(
                      child: Icon(Icons.broken_image, color: Colors.white, size: 64),
                    ),
                  ),
                );
              },
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            if (imageUrls.length > 1)
              Positioned(
                bottom: 16,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${initialIndex + 1} / ${imageUrls.length}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 추천/비추천 버튼
  Widget _buildLikeDislikeButtons(BuildContext context, PostModel post, UserModel? currentUser) {
    final isLiked = currentUser != null && post.likedBy.contains(currentUser.id);
    final isDisliked = currentUser != null && post.dislikedBy.contains(currentUser.id);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // 추천 버튼
        InkWell(
          onTap: currentUser == null
              ? null
              : () => _toggleLike(context, post.id, currentUser.id, true),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: isLiked
                  ? Theme.of(context).colorScheme.primaryContainer
                  : Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isLiked ? Icons.thumb_up : Icons.thumb_up_outlined,
                  size: 24,
                  color: isLiked
                      ? Theme.of(context).colorScheme.onPrimaryContainer
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  '${post.likedBy.length}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: isLiked
                            ? Theme.of(context).colorScheme.onPrimaryContainer
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: isLiked ? FontWeight.bold : FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        // 비추천 버튼
        InkWell(
          onTap: currentUser == null
              ? null
              : () => _toggleLike(context, post.id, currentUser.id, false),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              color: isDisliked
                  ? Theme.of(context).colorScheme.errorContainer
                  : Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDisliked ? Icons.thumb_down : Icons.thumb_down_outlined,
                  size: 24,
                  color: isDisliked
                      ? Theme.of(context).colorScheme.onErrorContainer
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  '${post.dislikedBy.length}',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: isDisliked
                            ? Theme.of(context).colorScheme.onErrorContainer
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: isDisliked ? FontWeight.bold : FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// 추천/비추천 토글
  Future<void> _toggleLike(BuildContext context, String postId, String userId, bool isLike) async {
    try {
      await _postRepository.toggleLike(postId, userId, isLike);
      // 상태 업데이트를 위해 화면 새로고침
      setState(() {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('오류가 발생했습니다: $e')),
        );
      }
    }
  }

  /// 댓글 섹션
  Widget _buildCommentsSection(BuildContext context, PostModel post, UserModel? currentUser) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '댓글',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        // 댓글 목록 (작성 폼보다 위에)
        StreamBuilder<List<CommentModel>>(
          stream: _commentRepository.getCommentsStream(post.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Text('댓글을 불러오는 중 오류가 발생했습니다: ${snapshot.error}'),
              );
            }

            final comments = snapshot.data ?? [];
            if (comments.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Text(
                    '댓글이 없습니다',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: comments.length,
              itemBuilder: (context, index) {
                final comment = comments[index];
                return _buildCommentItem(context, comment, currentUser);
              },
            );
          },
        ),
        const SizedBox(height: 16),
        // 댓글 작성 폼 (목록 아래)
        if (currentUser != null) _buildCommentForm(context, post.id, currentUser.id, currentUser.name),
      ],
    );
  }

  /// 댓글 작성 폼
  Widget _buildCommentForm(BuildContext context, String postId, String userId, String userName) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: '댓글을 입력하세요...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              maxLines: 3,
              minLines: 1,
              // onChanged 제거 - ValueListenableBuilder로 처리
            ),
            const SizedBox(height: 8),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _commentController,
              builder: (context, value, child) {
                final hasText = value.text.trim().isNotEmpty;
                return Row(
                  children: [
                    Checkbox(
                      value: _isAnonymousComment,
                      onChanged: (checkboxValue) {
                        setState(() {
                          _isAnonymousComment = checkboxValue ?? false;
                        });
                      },
                    ),
                    const Text('익명으로 작성'),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        _commentController.clear();
                        setState(() {
                          _isAnonymousComment = false;
                        });
                      },
                      child: const Text('취소'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: hasText
                          ? () => _submitComment(context, postId, userId, userName)
                          : null,
                      child: const Text('작성'),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 댓글 작성
  Future<void> _submitComment(BuildContext context, String postId, String userId, String userName) async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;

    try {
      await _commentRepository.createComment(
        postId: postId,
        content: content,
        authorId: userId,
        authorName: userName,
        isAnonymous: _isAnonymousComment,
      );

      _commentController.clear();
      setState(() {
        _isAnonymousComment = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('댓글이 작성되었습니다')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('댓글 작성 중 오류가 발생했습니다: $e')),
        );
      }
    }
  }

  /// 댓글 아이템
  Widget _buildCommentItem(BuildContext context, CommentModel comment, UserModel? currentUser) {
    final dateFormat = DateFormat('yyyy-MM-dd HH:mm');
    final isUpdated = comment.createdAt != comment.updatedAt;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: FutureBuilder(
          future: _userRepository.getUser(comment.authorId),
          builder: (context, snapshot) {
            final author = snapshot.data;
            final authorName = comment.isAnonymous
                ? '익명'
                : (author?.name ?? comment.authorName ?? '알 수 없음');
            final authorProfileImageUrl = comment.isAnonymous ? null : author?.profileImageUrl;

            return CircleAvatar(
              radius: 16,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              backgroundImage: authorProfileImageUrl != null
                  ? CachedNetworkImageProvider(authorProfileImageUrl)
                  : null,
              child: authorProfileImageUrl == null
                  ? Text(
                      authorName.isNotEmpty ? authorName[0] : '?',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            );
          },
        ),
        title: Row(
          children: [
            Expanded(
              child: FutureBuilder(
                future: _userRepository.getUser(comment.authorId),
                builder: (context, snapshot) {
                  final authorName = comment.isAnonymous
                      ? '익명'
                      : (snapshot.data?.name ?? comment.authorName ?? '알 수 없음');
                  return Text(
                    authorName,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  );
                },
              ),
            ),
            if (comment.isAnonymous)
              Chip(
                label: const Text('익명'),
                labelStyle: const TextStyle(fontSize: 10),
                padding: EdgeInsets.zero,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(comment.content),
            const SizedBox(height: 4),
            Text(
              dateFormat.format(comment.createdAt) + (isUpdated ? ' (수정됨)' : ''),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        trailing: currentUser != null && comment.authorId == currentUser.id
            ? IconButton(
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => _deleteComment(context, comment.id),
              )
            : null,
      ),
    );
  }

  /// 댓글 삭제
  Future<void> _deleteComment(BuildContext context, String commentId) async {
    // 삭제 중 로딩 다이얼로그 표시
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      await _commentRepository.deleteComment(commentId);
      
      if (mounted) {
        // 로딩 다이얼로그 닫기
        Navigator.of(context).pop();
        
        // 성공 피드백 표시
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('댓글이 삭제되었습니다'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        // 로딩 다이얼로그 닫기
        Navigator.of(context).pop();
        
        // 오류 피드백 표시
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('댓글 삭제 중 오류가 발생했습니다: $e'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }


  void _showDeleteDialog(BuildContext context, PostModel post) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('게시글 삭제'),
        content: const Text('정말 이 게시글을 삭제하시겠습니까?\n삭제된 게시글은 복구할 수 없습니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await _deletePost(context, post.id);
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

  Future<void> _deletePost(BuildContext context, String postId) async {
    // 삭제 중 로딩 다이얼로그 표시
    if (!mounted) return;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    try {
      await _postRepository.deletePost(postId);
      
      if (mounted) {
        // 로딩 다이얼로그 닫기
        Navigator.of(context).pop();
        
        // 성공 피드백 표시
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('게시글이 삭제되었습니다'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
        
        // 게시글 상세 화면 닫기
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        // 로딩 다이얼로그 닫기
        Navigator.of(context).pop();
        
        // 오류 피드백 표시
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('게시글 삭제 중 오류가 발생했습니다: $e'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }
}

