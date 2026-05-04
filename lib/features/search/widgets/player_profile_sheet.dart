import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

class PlayerProfileSheet extends StatelessWidget {
  final String userId;
  final String username;
  final String avatarColor;
  final String? avatarUrl;
  final int wins;
  final int losses;
  final int coins;
  final double winRate;
  final String bio;
  final bool isSelf;
  final VoidCallback onMessage;
  final VoidCallback onViewFullProfile;

  const PlayerProfileSheet({
    super.key,
    required this.userId,
    required this.username,
    required this.avatarColor,
    this.avatarUrl,
    required this.wins,
    required this.losses,
    required this.coins,
    required this.winRate,
    required this.bio,
    required this.isSelf,
    required this.onMessage,
    required this.onViewFullProfile,
  });

  Color _parseAvatarColor(String raw) {
    final value = raw.replaceAll('#', '');
    if (value.length == 6) {
      return Color(int.parse('0xFF$value'));
    }
    return Color(int.parse('0x$value'));
  }

  Widget _buildAvatar(Color color) {
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl!,
          width: 104.r,
          height: 104.r,
          fit: BoxFit.cover,
          errorWidget: (context, url, error) => _fallbackAvatar(color),
        ),
      );
    }

    return _fallbackAvatar(color);
  }

  Widget _fallbackAvatar(Color color) {
    return Container(
      width: 104.r,
      height: 104.r,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.25),
      ),
      child: Center(
        child: Text(
          username.isEmpty ? 'R' : username.substring(0, 1).toUpperCase(),
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 36.sp,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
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
          SizedBox(height: 6.h),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.sp,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = _parseAvatarColor(avatarColor);

    return SafeArea(
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.bgDark,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
        ),
        padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: AppColors.bgElevated,
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            SizedBox(height: 18.h),
            _buildAvatar(color),
            SizedBox(height: 16.h),
            Text(
              username,
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 22.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                _buildStatItem('Wins', wins.toString(), AppColors.success),
                _buildStatItem('Losses', losses.toString(), AppColors.error),
                _buildStatItem(
                    'Win Rate', '${winRate.round()}%', AppColors.accent),
              ],
            ),
            SizedBox(height: 18.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(color: AppColors.bgElevated, width: 1),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.monetization_on_rounded,
                          color: AppColors.coin, size: 18.r),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Text(
                          '$coins coins',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    bio.isEmpty
                        ? 'No bio available. This racer keeps quiet before the race.'
                        : bio,
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            SizedBox(height: 18.h),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 44.h,
                    child: ElevatedButton(
                      onPressed: isSelf ? null : onMessage,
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
                          child: Text(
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
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: SizedBox(
                    height: 44.h,
                    child: OutlinedButton(
                      onPressed: onViewFullProfile,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                            color: AppColors.textSecondary.withOpacity(0.3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                      ),
                      child: Text(
                        'VIEW FULL PROFILE',
                        style: TextStyle(
                          fontFamily: 'Orbitron',
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
