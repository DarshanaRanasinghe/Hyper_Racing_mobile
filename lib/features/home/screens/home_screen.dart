import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/gradient_button.dart';
import '../../../models/home_models.dart';
import '../providers/home_provider.dart';

class HomeDashboardScreen extends ConsumerStatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  ConsumerState<HomeDashboardScreen> createState() =>
      _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends ConsumerState<HomeDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: _buildAppBar(context, ref),
      body: RefreshIndicator(
        onRefresh: () => ref.read(homeProvider.notifier).refresh(),
        color: AppColors.primary,
        backgroundColor: AppColors.bgCard,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Player Stats Header
              _buildPlayerStatsHeader(ref),
              SizedBox(height: 24.h),

              // Coin Balance Widget
              _buildCoinBalanceWidget(ref),
              SizedBox(height: 24.h),

              // Active Challenges Section
              _buildActiveChallengesSection(ref),
              SizedBox(height: 24.h),

              // Recent Race Results Section
              _buildRecentRacesSection(ref),
              SizedBox(height: 24.h),

              // Leaderboard Preview Section
              _buildLeaderboardSection(context, ref),
              SizedBox(height: 24.h),

              // Recent Chats Section
              _buildRecentChatsSection(context, ref),
              SizedBox(height: 24.h),
            ],
          ),
        ),
      ),
    );
  }

  /// Build app bar with user avatar, title, and coin display
  PreferredSizeWidget _buildAppBar(BuildContext context, WidgetRef ref) {
    return AppBar(
      backgroundColor: AppColors.bgDark,
      elevation: 0,
      leadingWidth: 56.w,
      leading: Padding(
        padding: EdgeInsets.all(8.w),
        child: _buildUserAvatar(ref),
      ),
      title: ShaderMask(
        shaderCallback: (bounds) =>
            AppColors.primaryGradient.createShader(bounds),
        child: const Text(
          'HYPER RACING',
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: 1.5,
          ),
        ),
      ),
      centerTitle: true,
      actions: [
        // Coin display
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w),
          child: Center(
            child: _buildCoinDisplay(ref),
          ),
        ),
        // Dev panel button
        if (kDebugMode)
          IconButton(
            icon: const Icon(
              Icons.build_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
            onPressed: () => context.push('/dev-panel'),
          ),
      ],
    );
  }

  /// Build user avatar circle
  Widget _buildUserAvatar(WidgetRef ref) {
    final userProfile = ref.watch(userProfileProvider);

    return userProfile.when(
      data: (profile) {
        // Parse avatar color
        Color avatarColor;
        try {
          avatarColor = Color(int.parse('0xFF${profile.avatarColor}'));
        } catch (e) {
          avatarColor = AppColors.primary;
        }

        // If avatar URL exists, use cached image
        if (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(12.r),
            child: CachedNetworkImage(
              imageUrl: profile.avatarUrl!,
              fit: BoxFit.cover,
              placeholder: (context, url) => Container(
                decoration: BoxDecoration(
                  color: avatarColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Center(
                  child: Text(
                    profile.username.isNotEmpty
                        ? profile.username[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                decoration: BoxDecoration(
                  color: avatarColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Center(
                  child: Text(
                    profile.username.isNotEmpty
                        ? profile.username[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // Show avatar with initials
        return Container(
          decoration: BoxDecoration(
            color: avatarColor,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Center(
            child: Text(
              profile.username.isNotEmpty
                  ? profile.username[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        );
      },
      loading: () => Container(
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
      error: (error, st) => Container(
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(12.r),
        ),
      ),
    );
  }

  /// Build coin display in app bar
  Widget _buildCoinDisplay(WidgetRef ref) {
    final userProfile = ref.watch(userProfileProvider);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.monetization_on_rounded,
          color: AppColors.accent,
          size: 18.sp,
        ),
        SizedBox(width: 4.w),
        userProfile.when(
          data: (profile) {
            return Text(
              '${profile.coins}',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            );
          },
          loading: () => SizedBox(
            width: 20.w,
            height: 12.sp,
            child: const CircularProgressIndicator(
              strokeWidth: 1,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent),
            ),
          ),
          error: (error, st) => Text(
            '?',
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.error,
            ),
          ),
        ),
      ],
    );
  }

  /// Build player stats header card
  Widget _buildPlayerStatsHeader(WidgetRef ref) {
    final userProfile = ref.watch(userProfileProvider);

    return userProfile.when(
      data: (profile) {
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(16.r),
            border: Border(
              left: BorderSide(
                color: AppColors.primary,
                width: 4.w,
              ),
            ),
          ),
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Username
              Text(
                profile.username,
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 12.h),

              // Stats row
              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      label: 'WINS',
                      value: '${profile.wins}',
                      color: AppColors.success,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _buildStatCard(
                      label: 'LOSSES',
                      value: '${profile.losses}',
                      color: AppColors.error,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _buildStatCard(
                      label: 'WIN RATE',
                      value: profile.winRateFormatted,
                      color: AppColors.accent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
      loading: () => _buildShimmerCard(),
      error: (error, st) => _buildErrorCard('Failed to load profile'),
    );
  }

  /// Build individual stat card
  Widget _buildStatCard({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12.r),
      ),
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 8.sp,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  /// Build coin balance widget
  Widget _buildCoinBalanceWidget(WidgetRef ref) {
    final userProfile = ref.watch(userProfileProvider);

    return userProfile.when(
      data: (profile) {
        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.bgCard,
            borderRadius: BorderRadius.circular(16.r),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withOpacity(0.15),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: EdgeInsets.symmetric(vertical: 24.h, horizontal: 16.w),
          child: Column(
            children: [
              // Coin icon
              Icon(
                Icons.monetization_on_rounded,
                color: AppColors.accent,
                size: 32.sp,
              ),
              SizedBox(height: 12.h),

              // Coin amount with animation
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: profile.coins, end: profile.coins),
                duration: const Duration(milliseconds: 800),
                builder: (context, value, _) {
                  return Text(
                    '$value',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 40.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  );
                },
              ),
              SizedBox(height: 8.h),

              // Label
              Text(
                'COINS',
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                  letterSpacing: 3,
                ),
              ),
            ],
          ),
        );
      },
      loading: () => _buildShimmerCard(height: 200),
      error: (error, st) => _buildErrorCard('Failed to load coins'),
    );
  }

  /// Build active challenges section
  Widget _buildActiveChallengesSection(WidgetRef ref) {
    final homeData = ref.watch(homeProvider);

    return homeData.when(
      data: (data) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'ACTIVE CHALLENGES',
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                        letterSpacing: 2,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(4.r),
                      ),
                      padding:
                          EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                      child: Text(
                        '${data.activeChallenges.length}',
                        style: TextStyle(
                          fontSize: 8.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                if (data.activeChallenges.length > 3)
                  GestureDetector(
                    onTap: () {
                      // Navigate to all challenges
                    },
                    child: Text(
                      'See all',
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(height: 12.h),

            // Challenges list or empty state
            if (data.activeChallenges.isEmpty)
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.bgElevated,
                  ),
                ),
                padding: EdgeInsets.all(24.w),
                child: Column(
                  children: [
                    Text(
                      'No active challenges',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    SizedBox(
                      width: double.infinity,
                      child: GradientButton(
                        label: 'Find a Player',
                        isLoading: false,
                        onPressed: () {
                          // Navigate to search tab
                        },
                      ),
                    ),
                  ],
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: (data.activeChallenges.length > 3
                    ? 3
                    : data.activeChallenges.length),
                itemBuilder: (context, index) {
                  final challenge = data.activeChallenges[index];
                  return _buildChallengCard(challenge, () {
                    // Navigate to chat
                  });
                },
              ),
          ],
        );
      },
      loading: () => Column(
        children: [
          Row(
            children: [
              Text(
                'ACTIVE CHALLENGES',
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildShimmerCard(),
        ],
      ),
      error: (error, st) => _buildErrorCard('Failed to load challenges'),
    );
  }

  /// Build individual challenge card
  Widget _buildChallengCard(
    ActiveChallenge challenge,
    VoidCallback onTap,
  ) {
    // Parse avatar color
    Color avatarColor;
    try {
      avatarColor = Color(int.parse('0xFF${challenge.opponentAvatarColor}'));
    } catch (e) {
      avatarColor = AppColors.primary;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 8.h),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: AppColors.bgElevated,
          ),
        ),
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            // Opponent avatar
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: avatarColor,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Text(
                  challenge.opponentUsername.isNotEmpty
                      ? challenge.opponentUsername[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),

            // Opponent name and status
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    challenge.opponentUsername,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    challenge.isChallenger
                        ? 'You challenged'
                        : 'Challenged you',
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // Coins
            Text(
              '+${challenge.coinAmount}',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            SizedBox(width: 8.w),

            // Status badge
            Container(
              decoration: BoxDecoration(
                color: challenge.isWaitingStatus
                    ? const Color(0xFFFFD600).withOpacity(0.2)
                    : AppColors.success.withOpacity(0.2),
                borderRadius: BorderRadius.circular(6.r),
              ),
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              child: Text(
                challenge.statusBadgeText,
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 8.sp,
                  fontWeight: FontWeight.w700,
                  color: challenge.isWaitingStatus
                      ? AppColors.accent
                      : AppColors.success,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build recent races section
  Widget _buildRecentRacesSection(WidgetRef ref) {
    final homeData = ref.watch(homeProvider);

    return homeData.when(
      data: (data) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'RECENT RACES',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 12.h),

            // Races list or empty state
            if (data.recentResults.isEmpty)
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: AppColors.bgElevated,
                  ),
                ),
                padding: EdgeInsets.all(16.w),
                child: Center(
                  child: Text(
                    'No races yet. Send a challenge to get started!',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: (data.recentResults.length > 5
                    ? 5
                    : data.recentResults.length),
                itemBuilder: (context, index) {
                  final result = data.recentResults[index];
                  return _buildRaceResultCard(result);
                },
              ),
          ],
        );
      },
      loading: () => Column(
        children: [
          Text(
            'RECENT RACES',
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
              letterSpacing: 2,
            ),
          ),
          SizedBox(height: 12.h),
          _buildShimmerCard(),
        ],
      ),
      error: (error, st) => _buildErrorCard('Failed to load races'),
    );
  }

  /// Build individual race result card
  Widget _buildRaceResultCard(RaceResult result) {
    final backgroundColor = result.isWin
        ? const Color(0xFF001A00).withOpacity(0.5)
        : const Color(0xFF1A0000).withOpacity(0.5);

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: result.isWin
              ? AppColors.success.withOpacity(0.3)
              : AppColors.error.withOpacity(0.3),
        ),
      ),
      padding: EdgeInsets.all(12.w),
      child: Row(
        children: [
          // Win/Loss badge
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: result.isWin ? AppColors.success : AppColors.error,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Center(
              child: Icon(
                result.isWin ? Icons.check_rounded : Icons.close_rounded,
                color: Colors.white,
                size: 20.sp,
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // Match info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'vs ${result.opponentUsername}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  result.formattedTime,
                  style: TextStyle(
                    fontSize: 10.sp,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),

          // Coin change
          Text(
            '${result.coinChange > 0 ? '+' : ''}${result.coinChange}',
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: result.isWin ? AppColors.success : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }

  /// Build leaderboard section
  Widget _buildLeaderboardSection(BuildContext context, WidgetRef ref) {
    final homeData = ref.watch(homeProvider);

    return homeData.when(
      data: (data) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TOP RACERS',
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 2,
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    context.push('/leaderboard');
                  },
                  child: Text(
                    'View All',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 12.h),

            // Podium view (top 3)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 2nd place (left)
                if (data.leaderboard.length >= 2)
                  Expanded(
                    child: _buildPodiumCard(
                      entry: data.leaderboard[1],
                      position: 2,
                      borderColor: const Color(0xFFC0C0C0),
                    ),
                  )
                else
                  Expanded(child: SizedBox(height: 120.h)),

                SizedBox(width: 8.w),

                // 1st place (center, larger)
                Expanded(
                  flex: 1,
                  child: Transform.scale(
                    scale: 1.15,
                    child: _buildPodiumCard(
                      entry: data.leaderboard.isNotEmpty
                          ? data.leaderboard[0]
                          : null,
                      position: 1,
                      borderColor: AppColors.accent,
                    ),
                  ),
                ),

                SizedBox(width: 8.w),

                // 3rd place (right)
                if (data.leaderboard.length >= 3)
                  Expanded(
                    child: _buildPodiumCard(
                      entry: data.leaderboard[2],
                      position: 3,
                      borderColor: const Color(0xFFCD7F32),
                    ),
                  )
                else
                  Expanded(child: SizedBox(height: 120.h)),
              ],
            ),
          ],
        );
      },
      loading: () => Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOP RACERS',
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildShimmerCard(height: 140),
        ],
      ),
      error: (error, st) => _buildErrorCard('Failed to load leaderboard'),
    );
  }

  /// Build podium card for leaderboard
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
      padding: EdgeInsets.all(12.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Rank badge
          Container(
            decoration: BoxDecoration(
              color: borderColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20.r),
            ),
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: borderColor,
              ),
            ),
          ),
          SizedBox(height: 8.h),

          // Avatar
          Container(
            width: 48.w,
            height: 48.w,
            decoration: BoxDecoration(
              color: avatarColor,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Center(
              child: Text(
                entry.username.isNotEmpty
                    ? entry.username[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18.sp,
                ),
              ),
            ),
          ),
          SizedBox(height: 8.h),

          // Username (truncated)
          Text(
            entry.username.length > 8
                ? '${entry.username.substring(0, 8)}.'
                : entry.username,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 9.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 4.h),

          // Wins
          Text(
            '${entry.wins}W',
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }

  /// Build recent chats section
  Widget _buildRecentChatsSection(BuildContext buildContext, WidgetRef ref) {
    final recentChats = ref.watch(recentChatsProvider);

    return recentChats.when(
      data: (chats) {
        if (chats.isEmpty) {
          return SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              'RECENT MESSAGES',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
                letterSpacing: 2,
              ),
            ),
            SizedBox(height: 12.h),

            // Chat list
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: (chats.length > 3 ? 3 : chats.length),
              itemBuilder: (context, index) {
                final chat = chats[index];
                return _buildChatItem(chat, () {
                  buildContext.push('/chat/${chat.chatId}', extra: {
                    'otherUserId': chat.otherUserId,
                    'otherUsername': chat.otherUsername,
                    'otherAvatarColor': chat.otherAvatarColor,
                  });
                });
              },
            ),
          ],
        );
      },
      loading: () => SizedBox.shrink(),
      error: (error, st) => SizedBox.shrink(),
    );
  }

  /// Build individual chat item
  Widget _buildChatItem(RecentChat chat, VoidCallback onTap) {
    // Parse avatar color
    Color avatarColor;
    try {
      avatarColor = Color(int.parse('0xFF${chat.otherAvatarColor}'));
    } catch (e) {
      avatarColor = AppColors.primary;
    }

    // Truncate message to 30 chars
    final truncatedMessage = chat.lastMessage.length > 30
        ? '${chat.lastMessage.substring(0, 30)}...'
        : chat.lastMessage;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 8.h),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: AppColors.bgElevated,
          ),
        ),
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: avatarColor,
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Center(
                child: Text(
                  chat.otherUsername.isNotEmpty
                      ? chat.otherUsername[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            SizedBox(width: 12.w),

            // Chat info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.otherUsername,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    truncatedMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.sp,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // Time
            Text(
              chat.formattedTime,
              style: TextStyle(
                fontSize: 9.sp,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build shimmer loading placeholder
  Widget _buildShimmerCard({double height = 100}) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12.r),
      ),
    );
  }

  /// Build error card
  Widget _buildErrorCard(String message) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.error.withOpacity(0.3),
        ),
      ),
      padding: EdgeInsets.all(16.w),
      child: Column(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 24.sp,
          ),
          SizedBox(height: 8.h),
          Text(
            message,
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColors.error,
            ),
          ),
          SizedBox(height: 8.h),
          TextButton(
            onPressed: () {
              // Retry
            },
            child: Text(
              'Tap to retry',
              style: TextStyle(
                fontSize: 10.sp,
                color: AppColors.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
