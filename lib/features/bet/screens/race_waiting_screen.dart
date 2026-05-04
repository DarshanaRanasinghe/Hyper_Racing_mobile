import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/bet_service.dart';
import '../../../core/theme/app_colors.dart';

class RaceWaitingScreen extends ConsumerStatefulWidget {
  final String betId;
  final int coinAmount;
  final String currentUserId;
  final String otherUsername;
  final String chatId;

  const RaceWaitingScreen({
    super.key,
    required this.betId,
    required this.coinAmount,
    required this.currentUserId,
    required this.otherUsername,
    required this.chatId,
  });

  @override
  ConsumerState<RaceWaitingScreen> createState() => _RaceWaitingScreenState();
}

class _RaceWaitingScreenState extends ConsumerState<RaceWaitingScreen> {
  late final RealtimeSubscription _subscription;
  String _status = 'pending';
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _subscription = BetService().subscribeToBetStatus(
      widget.betId,
      _handleStatusUpdate,
    );
    _refreshBetStatus();
  }

  Future<void> _refreshBetStatus() async {
    try {
      final bet = await BetService().getBet(widget.betId);
      if (!mounted) return;
      final status = bet['status']?.toString() ?? 'pending';
      setState(() {
        _status = status;
      });
      if (status == 'completed') {
        _handleStatusUpdate(status, bet['winnerId']?.toString());
      }
    } catch (_) {
      // ignore failures; realtime updates will handle the flow.
    }
  }

  void _handleStatusUpdate(String status, String? winnerId) {
    if (!mounted || _isNavigating) return;
    setState(() {
      _status = status;
    });

    if (status == 'completed' && winnerId != null && winnerId.isNotEmpty) {
      _isNavigating = true;
      final isWinner = widget.currentUserId == winnerId;
      context.pushReplacement(
        '/bet-result/${widget.betId}',
        extra: {
          'isWinner': isWinner,
          'coinAmount': widget.coinAmount,
          'otherUsername': widget.otherUsername,
          'currentUserId': widget.currentUserId,
          'chatId': widget.chatId,
        },
      );
    }
  }

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'RACE READY',
                style: TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16.h),
              Container(
                padding: EdgeInsets.all(22.w),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(24.r),
                  border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Text(
                      '$_status'.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 14,
                        letterSpacing: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _playerCard('YOU', widget.currentUserId),
                        Text(
                          'VS',
                          style: TextStyle(
                            color: AppColors.accent,
                            fontSize: 20.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        _playerCard('OPPONENT', widget.otherUsername),
                      ],
                    ),
                    SizedBox(height: 20.h),
                    Text(
                      '${widget.coinAmount} COINS ON THE LINE',
                      style: const TextStyle(
                        fontFamily: 'Orbitron',
                        fontSize: 16,
                        color: AppColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 32.h),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      color: AppColors.accent,
                    ),
                    SizedBox(height: 22.h),
                    Text(
                      'Waiting for the Unity race result...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      'The race outcome will be shown automatically once it completes.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => context.go('/home'),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                  ),
                  child: const Text(
                    'RETURN TO HOME',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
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

  Widget _playerCard(String title, String label) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 12.w),
        decoration: BoxDecoration(
          color: AppColors.bgDark,
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Orbitron',
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Orbitron',
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
