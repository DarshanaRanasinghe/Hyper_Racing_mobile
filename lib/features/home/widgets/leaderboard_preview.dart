import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

class LeaderboardPreview extends StatelessWidget {
  const LeaderboardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock leaderboard data
    final topRacers = [
      LeaderboardEntry(
        rank: 1,
        playerName: 'ShadowNinja',
        score: 15850,
        avatar: '👑',
      ),
      LeaderboardEntry(
        rank: 2,
        playerName: 'ThunderBolt',
        score: 15240,
        avatar: '⚡',
      ),
      LeaderboardEntry(
        rank: 3,
        playerName: 'PhantomRacer',
        score: 14980,
        avatar: '👻',
      ),
    ];

    return Column(
      children: List.generate(
        topRacers.length,
        (index) => Padding(
          padding: EdgeInsets.only(bottom: 12.h),
          child: _LeaderboardRank(
            entry: topRacers[index],
            isYourRank: index == 0,
          ),
        ),
      ),
    );
  }
}

class LeaderboardEntry {
  final int rank;
  final String playerName;
  final int score;
  final String avatar;

  LeaderboardEntry({
    required this.rank,
    required this.playerName,
    required this.score,
    required this.avatar,
  });
}

class _LeaderboardRank extends StatelessWidget {
  final LeaderboardEntry entry;
  final bool isYourRank;

  const _LeaderboardRank({
    required this.entry,
    this.isYourRank = false,
  });

  @override
  Widget build(BuildContext context) {
    final rankColor = entry.rank == 1
        ? AppColors.accent
        : entry.rank == 2
            ? const Color(0xFFC0C0C0) // Silver
            : const Color(0xFFCD7F32); // Bronze

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isYourRank ? AppColors.primary : AppColors.bgElevated,
          width: isYourRank ? 1.5 : 1,
        ),
        boxShadow: isYourRank
            ? [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          // Rank Badge
          Container(
            width: 36.r,
            height: 36.r,
            decoration: BoxDecoration(
              color: rankColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(
                color: rankColor.withOpacity(0.5),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Text(
                '#${entry.rank}',
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: rankColor,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // Player Avatar & Name
          Container(
            width: 36.r,
            height: 36.r,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Center(
              child: Text(
                entry.avatar,
                style: TextStyle(fontSize: 18.sp),
              ),
            ),
          ),
          SizedBox(width: 12.w),

          Expanded(
            child: Text(
              entry.playerName,
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
                letterSpacing: 0.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Score
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 12.w,
              vertical: 6.h,
            ),
            decoration: BoxDecoration(
              color: rankColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(
                color: rankColor.withOpacity(0.4),
                width: 1,
              ),
            ),
            child: Text(
              entry.score.toString(),
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: rankColor,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
