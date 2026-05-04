import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/services/chat_service.dart';
import '../../../core/services/profile_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/bet_provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/bet_bottom_sheet.dart';
import '../widgets/bet_message_bubble.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String otherUserId;
  final String otherUsername;
  final String otherAvatarColor;
  final String otherAvatarUrl;

  const ChatRoomScreen({
    super.key,
    required this.chatId,
    required this.otherUserId,
    required this.otherUsername,
    required this.otherAvatarColor,
    required this.otherAvatarUrl,
  });

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final Future<Profile> _otherProfileFuture;

  @override
  void initState() {
    super.initState();
    _otherProfileFuture = ProfileService().getUserProfile(widget.otherUserId);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<void> _sendMessage(String senderId) async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;
    try {
      await ref.read(chatNotifierProvider(widget.chatId).notifier).sendMessage(
            senderId: senderId,
            content: content,
          );
      _messageController.clear();
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to send message. ${error.toString()}',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Color _parseAvatarColor(String raw) {
    final value = raw.replaceAll('#', '');
    if (value.length == 6) {
      return Color(int.parse('0xFF$value'));
    }
    return Color(int.parse('0x$value'));
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final messagesAsync = ref.watch(chatMessagesProvider(widget.chatId));
    final notifierState = ref.watch(chatNotifierProvider(widget.chatId));
    final avatarColor = _parseAvatarColor(widget.otherAvatarColor);

    final currentUser = authState.asData?.value;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: avatarColor.withOpacity(0.2),
              ),
              child: Center(
                child: widget.otherAvatarUrl.isNotEmpty
                    ? ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: widget.otherAvatarUrl,
                          width: 44.w,
                          height: 44.w,
                          fit: BoxFit.cover,
                          errorWidget: (context, url, error) => Text(
                            widget.otherUsername.isEmpty
                                ? 'R'
                                : widget.otherUsername
                                    .substring(0, 1)
                                    .toUpperCase(),
                            style: TextStyle(
                              fontFamily: 'Orbitron',
                              fontSize: 20.sp,
                              fontWeight: FontWeight.w700,
                              color: avatarColor,
                            ),
                          ),
                        ),
                      )
                    : Text(
                        widget.otherUsername.isEmpty
                            ? 'R'
                            : widget.otherUsername
                                .substring(0, 1)
                                .toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'Orbitron',
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                          color: avatarColor,
                        ),
                      ),
              ),
            ),
            SizedBox(width: 12.w),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.otherUsername,
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Racing Partner',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              if (currentUser == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Unable to place bet until you are signed in.'),
                    backgroundColor: AppColors.error,
                  ),
                );
                return;
              }

              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => BetBottomSheet(
                  currentUserId: currentUser.$id,
                  otherUserId: widget.otherUserId,
                  otherUsername: widget.otherUsername,
                  chatId: widget.chatId,
                ),
              );
            },
            icon: const Icon(Icons.flag_rounded),
            color: AppColors.primary,
          ),
          FutureBuilder<Profile>(
            future: _otherProfileFuture,
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const SizedBox.shrink();
              }
              final profile = snapshot.data!;
              return Container(
                margin: EdgeInsets.only(right: 12.w),
                padding: EdgeInsets.symmetric(
                  horizontal: 10.w,
                  vertical: 8.h,
                ),
                decoration: BoxDecoration(
                  color: AppColors.bgElevated,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.emoji_events_rounded,
                      color: AppColors.success,
                      size: 14.r,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      'W ${profile.wins}',
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: authState.when(
        data: (currentUser) {
          if (currentUser == null) {
            return Center(
              child: Text(
                'Authentication required.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            );
          }

          final canSend = _messageController.text.trim().isNotEmpty;
          return Column(
            children: [
              Expanded(
                child: messagesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                  error: (error, stackTrace) => _buildError(context, error),
                  data: (messages) {
                    if (messages.isEmpty) {
                      return Center(
                        child: Text(
                          'Start the conversation! Challenge them to a race ??',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 14.sp,
                          ),
                        ),
                      );
                    }

                    return ListView(
                      controller: _scrollController,
                      padding: EdgeInsets.symmetric(
                          horizontal: 16.w, vertical: 12.h),
                      children: _buildMessageWidgets(messages, currentUser.$id),
                    );
                  },
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.bgElevated,
                  border: Border(
                    top: BorderSide(color: AppColors.bgCard, width: 1),
                  ),
                ),
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: InputDecoration(
                          hintText: 'Type a message...',
                          hintStyle:
                              const TextStyle(color: AppColors.textMuted),
                          filled: true,
                          fillColor: AppColors.bgSurface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.r),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16.w,
                            vertical: 14.h,
                          ),
                        ),
                        onChanged: (_) {
                          setState(() {});
                        },
                      ),
                    ),
                    SizedBox(width: 10.w),
                    GestureDetector(
                      onTap:
                          canSend ? () => _sendMessage(currentUser.$id) : null,
                      child: Container(
                        width: 52.w,
                        height: 52.w,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14.r),
                          gradient: canSend
                              ? AppColors.primaryGradient
                              : const LinearGradient(
                                  colors: [
                                    AppColors.bgElevated,
                                    AppColors.bgSurface
                                  ],
                                ),
                        ),
                        child: Icon(
                          Icons.send_rounded,
                          color:
                              canSend ? Colors.white : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (notifierState.isLoading)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  child: const LinearProgressIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.bgSurface,
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => _buildError(context, error),
      ),
    );
  }

  Widget _buildError(BuildContext context, Object error) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Text(
          'Unable to load chat. ${error.toString()}',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }

  List<Widget> _buildMessageWidgets(
      List<ChatMessage> messages, String currentUserId) {
    final widgets = <Widget>[];
    DateTime? previousDate;

    for (final message in messages) {
      final messageDate = message.createdAt.toLocal();
      final isNewDay =
          previousDate == null || !isSameDay(previousDate, messageDate);
      if (isNewDay) {
        widgets.add(
          Padding(
            padding: EdgeInsets.symmetric(vertical: 12.h),
            child: Center(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: AppColors.bgElevated,
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  DateFormat.yMMMMd().format(messageDate),
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        );
      }

      if (message.type == 'bet') {
        widgets.add(
          BetMessageBubble(
            chatId: widget.chatId,
            currentUserId: currentUserId,
            otherUsername: widget.otherUsername,
            message: message,
          ),
        );
      } else {
        widgets.add(
            _buildMessageBubble(message, message.senderId == currentUserId));
      }
      previousDate = messageDate;
    }

    return widgets;
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildMessageBubble(ChatMessage message, bool isMine) {
    final createdAt = message.createdAt.toLocal();
    final avatarColor = _parseAvatarColor(widget.otherAvatarColor);
    final bubble = Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: isMine ? AppColors.primary : AppColors.bgCard,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(18.r),
          topRight: Radius.circular(18.r),
          bottomLeft: Radius.circular(isMine ? 18.r : 4.r),
          bottomRight: Radius.circular(isMine ? 4.r : 18.r),
        ),
      ),
      child: Text(
        message.content,
        style: TextStyle(
          color: isMine ? Colors.white : AppColors.textPrimary,
          fontSize: 14.sp,
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Column(
        crossAxisAlignment:
            isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isMine)
                Container(
                  width: 36.w,
                  height: 36.w,
                  margin: EdgeInsets.only(right: 8.w),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: avatarColor.withOpacity(0.2),
                  ),
                  child: Center(
                    child: Text(
                      widget.otherUsername.isEmpty
                          ? 'R'
                          : widget.otherUsername.substring(0, 1).toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: avatarColor,
                      ),
                    ),
                  ),
                ),
              Flexible(child: bubble),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            DateFormat.jm().format(createdAt),
            style: TextStyle(
              fontSize: 10.sp,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
