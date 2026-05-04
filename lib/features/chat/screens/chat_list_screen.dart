import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/services/chat_service.dart';
import '../../../core/theme/app_colors.dart';
import '../providers/chat_provider.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatsAsync = ref.watch(userChatsProvider);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        title: const Text('CHATS'),
        centerTitle: true,
      ),
      body: chatsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => _buildError(context, ref, error),
        data: (chats) {
          if (chats.isEmpty) {
            return _buildEmptyState(context);
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(userChatsProvider);
              await ref.read(userChatsProvider.future);
            },
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 16.w),
              itemCount: chats.length,
              separatorBuilder: (context, index) => SizedBox(height: 12.h),
              itemBuilder: (context, index) {
                final chat = chats[index];
                final isRecent =
                    DateTime.now().difference(chat.lastMessageTime).inMinutes <
                        5;

                return GestureDetector(
                  onTap: () {
                    context.go(
                      '/chat/${chat.chatId}',
                      extra: {
                        'otherUserId': chat.otherUserId,
                        'otherUsername': chat.otherUsername,
                        'otherAvatarColor': chat.otherAvatarColor,
                        'otherAvatarUrl': chat.otherAvatarUrl ?? '',
                      },
                    );
                  },
                  child: Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: AppColors.bgCard,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: AppColors.bgElevated,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        _buildAvatar(chat),
                        SizedBox(width: 14.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                chat.otherUsername,
                                style: TextStyle(
                                  fontFamily: 'Orbitron',
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                chat.lastMessage.isEmpty
                                    ? 'Start racing with your opponent.'
                                    : chat.lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              DateFormat.jm()
                                  .format(chat.lastMessageTime.toLocal()),
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColors.textMuted,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Row(
                              children: [
                                if (isRecent)
                                  Container(
                                    width: 10.w,
                                    height: 10.w,
                                    decoration: BoxDecoration(
                                      color: AppColors.error,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                if (isRecent) SizedBox(width: 8.w),
                                const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  color: AppColors.textSecondary,
                                  size: 16,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Unable to load conversations.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 14.h),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () {
                ref.invalidate(userChatsProvider);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 72.r,
              color: AppColors.textMuted.withOpacity(0.65),
            ),
            SizedBox(height: 18.h),
            Text(
              'No conversations yet. Find a player to race!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 15.sp,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 24.h),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 14.h),
              ),
              onPressed: () {
                context.go('/search');
              },
              child: const Text('Find Players'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(Chat chat) {
    final color = _parseAvatarColor(chat.otherAvatarColor);
    if (chat.otherAvatarUrl != null && chat.otherAvatarUrl!.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: chat.otherAvatarUrl!,
          width: 52.w,
          height: 52.w,
          fit: BoxFit.cover,
          errorWidget: (context, url, error) =>
              _fallbackAvatar(color, chat.otherUsername),
        ),
      );
    }

    return _fallbackAvatar(color, chat.otherUsername);
  }

  Widget _fallbackAvatar(Color color, String username) {
    return Container(
      width: 52.w,
      height: 52.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.25),
      ),
      child: Center(
        child: Text(
          username.isEmpty ? 'R' : username.substring(0, 1).toUpperCase(),
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }

  Color _parseAvatarColor(String raw) {
    final value = raw.replaceAll('#', '');
    if (value.length == 6) {
      return Color(int.parse('0xFF$value'));
    }
    return Color(int.parse('0x$value'));
  }
}
