import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/app_colors.dart';

class RaceResultsList extends StatelessWidget {
  const RaceResultsList({super.key});

  @override
  Widget build(BuildContext context) {
    // Mock race data
    final races = [
      RaceResult(
        opponentName: 'SpeedKing92',
        opponentAvatar: '👤',
        result: 'WIN',
        coinsWon: 250,
        timeAgo: '2h ago',
      ),
      RaceResult(
        opponentName: 'NitroX_Pro',
        opponentAvatar: '👤',
        result: 'LOSS',
        coinsWon: -150,
        timeAgo: '5h ago',
      ),
      RaceResult(
        opponentName: 'StormRacer',
        opponentAvatar: '👤',
        result: 'WIN',
        coinsWon: 300,
        timeAgo: '1d ago',
      ),
    ];

    return Column(
      children: List.generate(
        races.length,
        (index) => Padding(
          padding: EdgeInsets.only(bottom: 12.h),
          child: _RaceResultItem(race: races[index]),
        ),
      ),
    );
  }
}

class RaceResult {
  final String opponentName;
  final String opponentAvatar;
  final String result;
  final int coinsWon;
  final String timeAgo;

  RaceResult({
    required this.opponentName,
    required this.opponentAvatar,
    required this.result,
    required this.coinsWon,
    required this.timeAgo,
  });
}

class _RaceResultItem extends StatelessWidget {
  final RaceResult race;

  const _RaceResultItem({required this.race});

  @override
  Widget build(BuildContext context) {
    final isWin = race.result == 'WIN';
    final resultColor = isWin ? AppColors.success : AppColors.error;

    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: AppColors.bgElevated,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Opponent Avatar
          Container(
            width: 40.r,
            height: 40.r,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Center(
              child: Text(
                race.opponentAvatar,
                style: TextStyle(fontSize: 20.sp),
              ),
            ),
          ),
          SizedBox(width: 12.w),

          // Opponent Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  race.opponentName,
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
                SizedBox(height: 2.h),
                Text(
                  race.timeAgo,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),

          // Result Badge
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 10.w,
              vertical: 6.h,
            ),
            decoration: BoxDecoration(
              color: resultColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(6.r),
              border: Border.all(
                color: resultColor.withOpacity(0.4),
                width: 1,
              ),
            ),
            child: Text(
              race.result,
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: resultColor,
                letterSpacing: 0.5,
              ),
            ),
          ),
          SizedBox(width: 8.w),

          // Coins
          Text(
            '${race.coinsWon > 0 ? '+' : ''}${race.coinsWon}',
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: race.coinsWon > 0 ? AppColors.accent : AppColors.error,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
