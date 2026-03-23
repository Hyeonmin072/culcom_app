import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../common/widgets/app_bar_with_profile.dart';
import '../../../common/router/app_router.dart';
import '../../auth/provider/auth_state_provider.dart';
import '../../auth/model/user_model.dart';
import '../model/chat_model.dart';
import '../repository/chat_repository.dart';
import '../../auth/repository/user_repository.dart';
import '../../class/repository/class_repository.dart';
import '../../class/model/class_model.dart';

/// 채팅방 목록 화면
class ChatRoomListScreen extends ConsumerStatefulWidget {
  const ChatRoomListScreen({super.key});

  @override
  ConsumerState<ChatRoomListScreen> createState() => _ChatRoomListScreenState();
}

class _ChatRoomListScreenState extends ConsumerState<ChatRoomListScreen> {
  final ChatRepository _chatRepository = ChatRepository();
  final UserRepository _userRepository = UserRepository();
  final ClassRepository _classRepository = ClassRepository();

  @override
  Widget build(BuildContext context) {
    final currentUserAsync = ref.watch(currentUserProvider);

    return currentUserAsync.when(
      data: (user) {
        if (user == null) {
          return Scaffold(
            appBar: const AppBarWithProfile(
              title: '채팅',
              showBackButton: false,
            ),
            body: const Center(child: Text('로그인이 필요합니다')),
          );
        }

        return Scaffold(
          appBar: const AppBarWithProfile(
            title: '채팅',
            showBackButton: false,
          ),
          body: user.isLeader
              ? // 리더인 경우 멤버 클래스와 리더 클래스를 합쳐서 채팅방 표시
              StreamBuilder<List<ClassModel>>(
                  stream: _classRepository.getUserClassesStream(user.id),
                  builder: (context, memberSnapshot) {
                    if (memberSnapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final memberClasses = memberSnapshot.data ?? [];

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

                        return _buildChatRoomList(context, user, uniqueClasses);
                      },
                    );
                  },
                )
              : // 리더가 아닌 경우 멤버 클래스만 표시
              StreamBuilder<List<ClassModel>>(
                  stream: _classRepository.getUserClassesStream(user.id),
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
                    return _buildChatRoomList(context, user, classes);
                  },
                ),
        );
      },
      loading: () => Scaffold(
        appBar: const AppBarWithProfile(
          title: '채팅',
          showBackButton: false,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: const AppBarWithProfile(
          title: '채팅',
          showBackButton: false,
        ),
        body: Center(child: Text('오류: $error')),
      ),
    );
  }

  Widget _buildChatRoomList(BuildContext context, UserModel user, List<ClassModel> classes) {
    return FutureBuilder<List<ChatRoomModel>>(
      future: _chatRepository.getUserAccessibleChatRooms(user, classes),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('오류: ${snapshot.error}'),
          );
        }

        final rooms = snapshot.data ?? [];

        if (rooms.isEmpty) {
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
                  user.isMember
                      ? '채팅방이 없습니다'
                      : (user.isLeader
                          ? '클래스를 생성하면 채팅방이 생성됩니다'
                          : '채팅방이 없습니다'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8.0),
          itemCount: rooms.length,
          itemBuilder: (context, index) {
            final room = rooms[index];
            return _buildChatRoomCard(context, room, user);
          },
        );
      },
    );
  }

  Widget _buildChatRoomCard(BuildContext context, ChatRoomModel room, UserModel user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: _getRoomColor(room.type),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            _getRoomIcon(room.type),
            color: Colors.white,
            size: 28,
          ),
        ),
        title: Text(
          room.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Row(
          children: [
            Chip(
              label: Text(_getRoomTypeLabel(room.type)),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            const SizedBox(width: 8),
            Text(
              _formatDate(room.createdAt),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
        trailing: StreamBuilder<int>(
          stream: _chatRepository.getUnreadMessageCount(room.id, user.id),
          builder: (context, snapshot) {
            final unreadCount = snapshot.data ?? 0;
            if (unreadCount > 0) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  unreadCount > 99 ? '99+' : '$unreadCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }
            return const Icon(Icons.chevron_right);
          },
        ),
        onTap: () {
          context.push(
            AppRouter.chatDetailPath,
            extra: {'roomId': room.id, 'roomName': room.name},
          );
        },
      ),
    );
  }

  Color _getRoomColor(String type) {
    switch (type) {
      case 'class':
        return Colors.blue;
      case 'level':
        return Colors.orange;
      case 'branch':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getRoomIcon(String type) {
    switch (type) {
      case 'class':
        return Icons.class_;
      case 'level':
        return Icons.workspace_premium;
      case 'branch':
        return Icons.business;
      default:
        return Icons.chat;
    }
  }

  String _getRoomTypeLabel(String type) {
    switch (type) {
      case 'class':
        return '클래스';
      case 'level':
        return '레벨';
      case 'branch':
        return '지점';
      default:
        return '채팅';
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return '방금 전';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}분 전';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}시간 전';
    } else if (difference.inDays < 7) {
      return DateFormat('E HH:mm').format(date);
    } else {
      return DateFormat('yy/MM/dd').format(date);
    }
  }
}
