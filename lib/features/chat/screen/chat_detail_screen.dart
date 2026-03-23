import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../model/chat_model.dart';
import '../repository/chat_repository.dart';
import '../../auth/model/user_model.dart';
import '../../auth/repository/user_repository.dart';

/// 채팅방 상세 화면
class ChatDetailScreen extends ConsumerStatefulWidget {
  final String roomId;
  final String roomName;

  const ChatDetailScreen({
    super.key,
    required this.roomId,
    required this.roomName,
  });

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final ChatRepository _chatRepository = ChatRepository();
  final UserRepository _userRepository = UserRepository();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final Map<String, UserModel?> _senderCache = {}; // 발신자 정보 캐시

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentUserAsync = ref.read(currentUserProvider);
      final currentUser = currentUserAsync.value;
      if (currentUser != null) {
        _chatRepository.markMessagesAsRead(widget.roomId, currentUser.id);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);

    return currentUserAsync.when(
      data: (user) {
        if (user == null) {
          return Scaffold(
            appBar: AppBarWithProfile(
              title: widget.roomName,
              showBackButton: true,
            ),
            body: const Center(child: Text('로그인이 필요합니다')),
          );
        }

        return Scaffold(
          appBar: AppBarWithProfile(
            title: widget.roomName,
            showBackButton: true,
          ),
          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<List<ChatMessageModel>>(
                  stream: _chatRepository.getMessagesStream(widget.roomId),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text('오류: ${snapshot.error}'),
                      );
                    }

                    final messages = snapshot.data ?? [];

                    if (messages.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 64,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '아직 메시지가 없습니다\n첫 메시지를 보내보세요!',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.builder(
                      controller: _scrollController,
                      reverse: true, // 하단부터 시작, 새 메시지가 자동으로 하단에 추가됨
                      padding: const EdgeInsets.all(16.0),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        return _buildMessageBubble(
                          context,
                          message,
                          user,
                          key: ValueKey('message_${message.id}'), // 각 메시지에 고유 키로 리빌드 최소화
                        );
                      },
                    );
                  },
                ),
              ),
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
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          decoration: InputDecoration(
                            hintText: '메시지를 입력하세요...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          maxLines: null,
                          textInputAction: TextInputAction.newline,
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filled(
                        onPressed: _sendMessage,
                        icon: const Icon(Icons.send),
                        style: IconButton.styleFrom(
                          padding: const EdgeInsets.all(12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => Scaffold(
        appBar: AppBarWithProfile(
          title: widget.roomName,
          showBackButton: true,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: AppBarWithProfile(
          title: widget.roomName,
          showBackButton: true,
        ),
        body: Center(child: Text('오류: $error')),
      ),
    );
  }

  Widget _buildMessageBubble(BuildContext context, ChatMessageModel message, UserModel user, {Key? key}) {
    final isMe = message.senderId == user.id;
    final dateFormat = DateFormat('HH:mm');

    // 상대방 메시지인 경우 프로필 이미지 URL 가져오기
    String? profileImageUrl = message.senderProfileImageUrl;
    if (!isMe && profileImageUrl == null && _senderCache.containsKey(message.senderId)) {
      profileImageUrl = _senderCache[message.senderId]?.profileImageUrl;
    }

    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMe) ...[
            // 프로필 사진과 이름을 세로로 배치
            FutureBuilder<UserModel?>(
              future: _getSenderInfo(message.senderId),
              builder: (context, snapshot) {
                final senderInfo = snapshot.data;
                final imageUrl = profileImageUrl ?? senderInfo?.profileImageUrl;
                final senderName = message.senderName.isNotEmpty 
                    ? message.senderName 
                    : (senderInfo?.name ?? '?');
                
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      backgroundImage: imageUrl != null
                          ? CachedNetworkImageProvider(imageUrl)
                          : null,
                      child: imageUrl == null
                          ? Text(
                              senderName.isNotEmpty ? senderName[0] : '?',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 40,
                      child: Text(
                        senderName,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(width: 10),
          ],
          // 메시지 버블 - 내용 길이에 맞게 조정
          Flexible(
            child: Align(
              alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
                child: IntrinsicWidth(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isMe
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).colorScheme.surfaceVariant,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(isMe ? 20 : 4),
                        bottomRight: Radius.circular(isMe ? 4 : 20),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          message.content,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: isMe
                                    ? Theme.of(context).colorScheme.onPrimary
                                    : Theme.of(context).colorScheme.onSurface,
                                height: 1.4,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Text(
                            dateFormat.format(message.createdAt),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: isMe
                                      ? Theme.of(context).colorScheme.onPrimary.withOpacity(0.7)
                                      : Theme.of(context).colorScheme.onSurfaceVariant,
                                  fontSize: 11,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<UserModel?> _getSenderInfo(String senderId) async {
    if (_senderCache.containsKey(senderId)) {
      return _senderCache[senderId];
    }
    
    try {
      final sender = await _userRepository.getUser(senderId);
      _senderCache[senderId] = sender;
      return sender;
    } catch (e) {
      return null;
    }
  }

  Future<void> _sendMessage() async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    final currentUserAsync = ref.read(currentUserProvider);
    final currentUser = currentUserAsync.value;
    if (currentUser == null) return;

    try {
      await _chatRepository.sendMessage(
        roomId: widget.roomId,
        senderId: currentUser.id,
        senderName: currentUser.name,
        senderProfileImageUrl: currentUser.profileImageUrl,
        content: content,
      );

      _messageController.clear();
      // reverse: true를 사용하므로 자동으로 하단에 표시됨
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('메시지 전송 실패: $e')),
        );
      }
    }
  }

}


