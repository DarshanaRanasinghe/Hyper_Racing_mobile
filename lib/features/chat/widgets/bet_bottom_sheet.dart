import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/services/bet_service.dart';
import '../../../core/widgets/gradient_button.dart';
import '../providers/bet_provider.dart';

class BetBottomSheet extends ConsumerStatefulWidget {
  final String currentUserId;
  final String otherUserId;
  final String otherUsername;
  final String chatId;

  const BetBottomSheet({
    super.key,
    required this.currentUserId,
    required this.otherUserId,
    required this.otherUsername,
    required this.chatId,
  });

  @override
  ConsumerState<BetBottomSheet> createState() => _BetBottomSheetState();
}

class _BetBottomSheetState extends ConsumerState<BetBottomSheet> {
  late Future<int> _balanceFuture;
  int _selectedAmount = 10;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _balanceFuture =
        ref.read(betServiceProvider).getUserCoins(widget.currentUserId);
  }

  void _updateSelectedAmount(int delta, int balance) {
    setState(() {
      final newValue = _selectedAmount + delta;
      _selectedAmount = newValue.clamp(10, max(balance, 10));
    });
  }

  Future<void> _sendChallenge(int balance) async {
    if (_isSending) return;
    if (_selectedAmount < 10 || _selectedAmount > balance) return;

    setState(() {
      _isSending = true;
    });

    try {
      final betId = await ref.read(betProvider.notifier).createBet(
            challengerId: widget.currentUserId,
            opponentId: widget.otherUserId,
            coinAmount: _selectedAmount,
            chatId: widget.chatId,
          );

      if (!mounted) return;
      Navigator.of(context).pop();
      context.push(
        '/bet-waiting/$betId',
        extra: {
          'coinAmount': _selectedAmount,
          'otherUsername': widget.otherUsername,
          'chatId': widget.chatId,
        },
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to send challenge. ${error.toString()}',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Widget _buildChip(String label, int value, int balance) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedAmount = min(balance, value);
          if (_selectedAmount < 10) {
            _selectedAmount = 10;
          }
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: AppColors.bgElevated,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColors.primary.withOpacity(0.16)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: 24.h),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24.r),
          topRight: Radius.circular(24.r),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 24.w,
          right: 24.w,
          top: 20.h,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24.h,
        ),
        child: FutureBuilder<int>(
          future: _balanceFuture,
          builder: (context, snapshot) {
            final balance = snapshot.data ?? 0;
            final exceedsBalance = _selectedAmount > balance;
            final enoughBalance =
                _selectedAmount <= balance && _selectedAmount >= 10;

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.flag_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                    SizedBox(width: 12.w),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'PLACE A BET',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 1.2,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Challenge your opponent with coins',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.bgElevated,
                        borderRadius: BorderRadius.circular(16.r),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.currency_bitcoin_rounded,
                            color: AppColors.accent,
                            size: 18,
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            snapshot.connectionState == ConnectionState.waiting
                                ? '...'
                                : balance.toString(),
                            style: TextStyle(
                              fontFamily: 'Orbitron',
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
                Center(
                  child: Column(
                    children: [
                      Text(
                        _selectedAmount.toString(),
                        style: TextStyle(
                          fontFamily: 'Orbitron',
                          fontSize: 48.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () => _updateSelectedAmount(-10, balance),
                            child: Container(
                              width: 54.w,
                              height: 54.w,
                              decoration: BoxDecoration(
                                color: AppColors.bgElevated,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.remove,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          SizedBox(width: 20.w),
                          GestureDetector(
                            onTap: () => _updateSelectedAmount(10, balance),
                            child: Container(
                              width: 54.w,
                              height: 54.w,
                              decoration: BoxDecoration(
                                color: AppColors.bgElevated,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.add,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 24.h),
                      Wrap(
                        spacing: 12.w,
                        runSpacing: 12.h,
                        children: [
                          _buildChip('+10', min(10, balance), balance),
                          _buildChip('+50', min(50, balance), balance),
                          _buildChip('+100', min(100, balance), balance),
                          _buildChip('+500', min(500, balance), balance),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 20.h),
                if (exceedsBalance)
                  Text(
                    'Not enough coins!',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColors.error,
                    ),
                  ),
                SizedBox(height: 16.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'If you win you get:',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '+$_selectedAmount coins',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'If you lose:',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          '-$_selectedAmount coins',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 24.h),
                GradientButton(
                  label: 'SEND CHALLENGE',
                  isLoading: _isSending ||
                      snapshot.connectionState == ConnectionState.waiting,
                  onPressed:
                      enoughBalance ? () => _sendChallenge(balance) : () {},
                ),
                SizedBox(height: 16.h),
                Center(
                  child: GestureDetector(
                    onTap:
                        _isSending ? null : () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 14.sp,
                        color: AppColors.textMuted,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
