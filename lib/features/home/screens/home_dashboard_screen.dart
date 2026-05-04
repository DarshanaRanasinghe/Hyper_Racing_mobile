import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/gradient_button.dart';
import '../widgets/coin_balance_widget.dart';
import '../widgets/challenges_card.dart';
import '../widgets/race_results_list.dart';
import '../widgets/leaderboard_preview.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            SizedBox(width: 8.w),
            const Text(
              'HYPER RACING',
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          if (kDebugMode)
            IconButton(
              icon: const Icon(Icons.build_rounded,
                  color: AppColors.textMuted, size: 20),
              onPressed: () => context.push('/dev-panel'),
            ),
          Padding(
            padding: EdgeInsets.only(right: 16.w),
            child: Center(
              child: GestureDetector(
                onTap: () {
                  // TODO: Open notifications
                },
                child: Badge(
                  label: const Text('2'),
                  backgroundColor: AppColors.error,
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textSecondary,
                    size: 24.r,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Coin Balance Widget
            const CoinBalanceWidget(),
            SizedBox(height: 24.h),

            // Quick Actions Row
            Row(
              children: [
                Expanded(
                  child: GradientButton(
                    label: 'Find Player',
                    isLoading: false,
                    onPressed: () {
                      // TODO: Navigate to search tab
                    },
                  ),
                ),
                SizedBox(width: 12.w),
                GestureDetector(
                  onTap: () {
                    // TODO: Open history/stats
                  },
                  child: Container(
                    height: 54.h,
                    width: 54.h,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(12.r),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.history_rounded,
                      color: Colors.white,
                      size: 24.r,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 24.h),

            // Active Challenges
            const ChallengesCard(),
            SizedBox(height: 24.h),

            // Recent Race Results
            Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'RECENT RACES',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // TODO: View all races
                    },
                    child: Text(
                      'VIEW ALL',
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const RaceResultsList(),
            SizedBox(height: 24.h),

            // Leaderboard Preview
            Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'TOP RACERS',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: 1.0,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      // TODO: Navigate to leaderboard
                    },
                    child: Text(
                      'SEE RANKING',
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const LeaderboardPreview(),
            SizedBox(height: 24.h),
          ],
        ),
      ),
    );
  }
}
