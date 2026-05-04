import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/profile_service.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';

class PlayerProfileScreen extends ConsumerStatefulWidget {
  final String userId;

  const PlayerProfileScreen({super.key, required this.userId});

  @override
  ConsumerState<PlayerProfileScreen> createState() =>
      _PlayerProfileScreenState();
}

class _PlayerProfileScreenState extends ConsumerState<PlayerProfileScreen> {
  bool _isLoading = false;

  Color _parseAvatarColor(String raw) {
    final value = raw.replaceAll('#', '');
    if (value.length == 6) {
      return Color(int.parse('0xFF$value'));
    }
    return Color(int.parse('0x$value'));
  }

  Future<void> _startChat(String currentUserId, Profile profile) async {
    if (currentUserId == profile.userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('You cannot start a chat with yourself.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final chatId = await ChatService().getOrCreateChat(
        currentUserId,
        profile.userId,
      );

      await context.push(
        '/chat/$chatId',
        extra: {
          'otherUserId': profile.userId,
          'otherUsername': profile.username,
          'otherAvatarColor': profile.avatarColor.value
              .toRadixString(16)
              .substring(2)
              .toUpperCase(),
          'otherAvatarUrl': profile.avatarUrl ?? '',
        },
      );
    } catch (error, stackTrace) {
      debugPrint('Chat start error: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not start chat: ${error.toString()}'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildStatTile(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        decoration: BoxDecoration(
          color: AppColors.bgElevated,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 18.sp,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.sp,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String? avatarUrl, Color color) {
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl,
          width: 128.r,
          height: 128.r,
          fit: BoxFit.cover,
          errorWidget: (context, url, error) => _buildFallbackAvatar(color),
        ),
      );
    }

    return _buildFallbackAvatar(color);
  }

  Widget _buildFallbackAvatar(Color color) {
    return Container(
      width: 128.r,
      height: 128.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.2),
      ),
      child: Center(
        child: Text(
          'P',
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 48.sp,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        title: const Text('PLAYER PROFILE'),
        centerTitle: true,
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

          return FutureBuilder<Profile>(
            future: ProfileService().getUserProfile(widget.userId),
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                );
              }

              if (snapshot.hasError || !snapshot.hasData) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Text(
                      'Unable to load profile.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                );
              }

              final profile = snapshot.data!;
              final isSelf = profile.userId == currentUser.$id;
              final avatarColor = _parseAvatarColor(profile.avatarColor.value
                  .toRadixString(16)
                  .substring(2)
                  .toUpperCase());

              return SingleChildScrollView(
                padding: EdgeInsets.all(16.r),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: 16.h),
                    _buildAvatar(profile.avatarUrl, avatarColor),
                    SizedBox(height: 16.h),
                    Text(
                      profile.username,
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 24.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      profile.email,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 22.h),
                    Row(
                      children: [
                        _buildStatTile(
                            'WINS', profile.wins.toString(), AppColors.success),
                        SizedBox(width: 12.w),
                        _buildStatTile('LOSSES', profile.losses.toString(),
                            AppColors.error),
                        SizedBox(width: 12.w),
                        _buildStatTile('WIN RATE',
                            '${profile.winRate.round()}%', AppColors.accent),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(18.w),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(20.r),
                        border:
                            Border.all(color: AppColors.bgElevated, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Coin Balance',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            '${profile.coins} coins',
                            style: TextStyle(
                              fontFamily: 'Orbitron',
                              fontSize: 20.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(18.w),
                      decoration: BoxDecoration(
                        color: AppColors.bgCard,
                        borderRadius: BorderRadius.circular(20.r),
                        border:
                            Border.all(color: AppColors.bgElevated, width: 1),
                      ),
                      child: Text(
                        profile.bio.isEmpty
                            ? 'No bio available. This player prefers to race quietly.'
                            : profile.bio,
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.textSecondary,
                          height: 1.6,
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    SizedBox(
                      width: double.infinity,
                      height: 48.h,
                      child: ElevatedButton(
                        onPressed: isSelf || _isLoading
                            ? null
                            : () => _startChat(currentUser.$id, snapshot.data!),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: Ink(
                          decoration: BoxDecoration(
                            gradient: isSelf
                                ? const LinearGradient(
                                    colors: [
                                      AppColors.bgElevated,
                                      AppColors.bgCard,
                                    ],
                                  )
                                : AppColors.primaryGradient,
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: Center(
                            child: _isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isSelf ? 'THIS IS YOU' : 'MESSAGE',
                                    style: TextStyle(
                                      fontFamily: 'Orbitron',
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: 1,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Text(
              'Unable to load profile.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}
