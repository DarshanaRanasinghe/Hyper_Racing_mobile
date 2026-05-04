import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';
import '../../../models/home_models.dart';
import '../providers/home_provider.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaderboard = ref.watch(leaderboardProvider);
    final userRank = ref.watch(userRankProvider);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        title: const Text('LEADERBOARD'),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(28.h),
          child: userRank.when(
            data: (rank) {
              if (rank != null) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Text(
                    'Your rank: #$rank',
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                );
              }
              return SizedBox(height: 28.h);
            },
            loading: () => SizedBox(height: 28.h),
            error: (error, st) => SizedBox(height: 28.h),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // Refresh leaderboard
          ref.refresh(leaderboardProvider);
          ref.refresh(userRankProvider);
        },
        color: AppColors.primary,
        backgroundColor: AppColors.bgCard,
        child: leaderboard.when(
          data: (entries) {
            if (entries.isEmpty) {
              return Center(
                child: Text(
                  'No leaderboard data available',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 14.sp,
                  ),
                ),
              );
            }

            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
              child: Column(
                children: [
                  // Top 3 podium view
                  _buildPodiumSection(entries),
                  SizedBox(height: 24.h),

                  // Full leaderboard list
                  _buildLeaderboardList(entries),
                ],
              ),
            );
          },
          loading: () => Center(
            child: CircularProgressIndicator(
              color: AppColors.primary,
            ),
          ),
          error: (error, st) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
                  size: 48.sp,
                ),
                SizedBox(height: 16.h),
                Text(
                  'Failed to load leaderboard',
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 14.sp,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Build podium section for top 3
  Widget _buildPodiumSection(List<LeaderboardEntry> entries) {
    return Column(
      children: [
        Text(
          'TOP 3',
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 2,
          ),
        ),
        SizedBox(height: 16.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 2nd place
            if (entries.length >= 2)
              Expanded(
                child: _buildPodiumCard(
                  entry: entries[1],
                  position: 2,
                  borderColor: const Color(0xFFC0C0C0),
                ),
              )
            else
              Expanded(child: SizedBox(height: 160.h)),

            SizedBox(width: 12.w),

            // 1st place (larger)
            Expanded(
              flex: 1,
              child: Transform.scale(
                scale: 1.2,
                child: _buildPodiumCard(
                  entry: entries.isNotEmpty ? entries[0] : null,
                  position: 1,
                  borderColor: AppColors.accent,
                ),
              ),
            ),

            SizedBox(width: 12.w),

            // 3rd place
            if (entries.length >= 3)
              Expanded(
                child: _buildPodiumCard(
                  entry: entries[2],
                  position: 3,
                  borderColor: const Color(0xFFCD7F32),
                ),
              )
            else
              Expanded(child: SizedBox(height: 160.h)),
          ],
        ),
      ],
    );
  }

  /// Build podium card
  Widget _buildPodiumCard({
    required LeaderboardEntry? entry,
    required int position,
    required Color borderColor,
  }) {
    if (entry == null) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12.r),
        ),
      );
    }

    // Parse avatar color
    Color avatarColor;
    try {
      avatarColor = Color(int.parse('0xFF${entry.avatarColor}'));
    } catch (e) {
      avatarColor = AppColors.primary;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: borderColor,
          width: 2.w,
        ),
      ),
      padding: EdgeInsets.all(16.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Medal emoji
          Text(
            position == 1
                ? '🥇'
                : position == 2
                    ? '🥈'
                    : '🥉',
            style: TextStyle(fontSize: 28.sp),
          ),
          SizedBox(height: 12.h),

          // Avatar
          Container(
            width: 56.w,
            height: 56.w,
            decoration: BoxDecoration(
              color: avatarColor,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Center(
              child: Text(
                entry.username.isNotEmpty
                    ? entry.username[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 20.sp,
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),

          // Username
          Text(
            entry.username,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 8.h),

          // Stats
          Container(
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(8.r),
            ),
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 6.h),
            child: Column(
              children: [
                Text(
                  '${entry.wins}W - ${entry.losses}L',
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  '${entry.winRateFormatted}',
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 9.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build full leaderboard list
  Widget _buildLeaderboardList(List<LeaderboardEntry> entries) {
    if (entries.length <= 3) {
      return SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FULL RANKINGS',
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textMuted,
            letterSpacing: 2,
          ),
        ),
        SizedBox(height: 12.h),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: entries.length - 3,
          itemBuilder: (context, index) {
            final entry = entries[index + 3];
            return _buildLeaderboardRow(entry);
          },
        ),
      ],
    );
  }

  /// Build leaderboard row
  Widget _buildLeaderboardRow(LeaderboardEntry entry) {
    // Parse avatar color
    Color avatarColor;
    try {
      avatarColor = Color(int.parse('0xFF${entry.avatarColor}'));
    } catch (e) {
      avatarColor = AppColors.primary;
    }

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.bgElevated,
        ),
      ),
      padding: EdgeInsets.all(12.w),
      child: Row(
        children: [
          // Rank
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Center(
              child: Text(
                '#${entry.rank}',
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // Avatar
          Container(
            width: 36.w,
            height: 36.w,
            decoration: BoxDecoration(
              color: avatarColor,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Center(
              child: Text(
                entry.username.isNotEmpty
                    ? entry.username[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // Username and stats
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.username,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  '${entry.wins}W - ${entry.losses}L • ${entry.winRateFormatted}',
                  style: TextStyle(
                    fontSize: 9.sp,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),

          // Coins
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Icon(
                Icons.monetization_on_rounded,
                color: AppColors.accent,
                size: 14.sp,
              ),
              Text(
                '${entry.coins}',
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
