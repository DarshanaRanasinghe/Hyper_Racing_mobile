import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';

class BetResultScreen extends ConsumerStatefulWidget {
  final String betId;
  final bool isWinner;
  final int coinAmount;
  final String otherUsername;
  final String currentUserId;
  final String chatId;
  final String otherUserId;
  final String otherAvatarColor;
  final String otherAvatarUrl;

  const BetResultScreen({
    super.key,
    required this.betId,
    required this.isWinner,
    required this.coinAmount,
    required this.otherUsername,
    required this.currentUserId,
    required this.chatId,
    required this.otherUserId,
    required this.otherAvatarColor,
    required this.otherAvatarUrl,
  });

  @override
  ConsumerState<BetResultScreen> createState() => _BetResultScreenState();
}

class _BetResultScreenState extends ConsumerState<BetResultScreen> {
  late Timer _countdownTimer;
  int _secondsRemaining = 10;
  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsRemaining--;
      });

      if (_secondsRemaining <= 0) {
        _countdownTimer.cancel();
        context.go('/home');
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isWinner ? 'YOU WIN!' : 'YOU LOST';
    final subtitle = widget.isWinner
        ? 'You earned ${widget.coinAmount} coins'
        : 'You lost ${widget.coinAmount} coins';
    final icon =
        widget.isWinner ? Icons.emoji_events : Icons.sentiment_dissatisfied;
    final iconColor = widget.isWinner ? AppColors.accent : AppColors.error;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 24),
              Center(
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 96.r,
                ),
              ),
              SizedBox(height: 28.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 32.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 24.h),
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(24.r),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'OPPONENT',
                      style: TextStyle(
                        fontFamily: 'Orbitron',
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Text(
                      widget.otherUsername,
                      style: const TextStyle(
                        fontFamily: 'Orbitron',
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      'BET ID',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.betId,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'Returning home in $_secondsRemaining seconds',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go('/home'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                  ),
                  child: const Text(
                    'RETURN HOME',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      color: Colors.black,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
