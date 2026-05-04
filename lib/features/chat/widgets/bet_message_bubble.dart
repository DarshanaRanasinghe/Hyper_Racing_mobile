import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:appwrite/appwrite.dart';

import '../../../core/services/bet_service.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/theme/app_colors.dart';

class BetMessageBubble extends ConsumerStatefulWidget {
  final String chatId;
  final String currentUserId;
  final String otherUsername;
  final ChatMessage message;

  const BetMessageBubble({
    super.key,
    required this.chatId,
    required this.currentUserId,
    required this.otherUsername,
    required this.message,
  });

  @override
  ConsumerState<BetMessageBubble> createState() => _BetMessageBubbleState();
}

class _BetMessageBubbleState extends ConsumerState<BetMessageBubble> {
  late final String _betId;
  late final int _coinAmount;
  late final String _challengerId;
  late final bool _isMine;
  String _status = 'pending';
  bool _isLoading = false;
  RealtimeSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    final betData = _parseBetData();
    _betId = betData['betId'] as String;
    _coinAmount = betData['coinAmount'] as int;
    _challengerId = betData['challengerId'] as String;
    _isMine = widget.currentUserId == _challengerId;
    _subscribeToBet();
    _fetchInitialStatus();
  }

  Map<String, dynamic> _parseBetData() {
    try {
      final decoded = jsonDecode(widget.message.content);
      final map = decoded is Map<String, dynamic> ? decoded : {};
      return {
        'betId': map['betId']?.toString() ?? '',
        'coinAmount': int.tryParse(map['coinAmount']?.toString() ?? '') ?? 0,
        'challengerId': map['challengerId']?.toString() ?? '',
      };
    } catch (_) {
      return {'betId': '', 'coinAmount': 0, 'challengerId': ''};
    }
  }

  Future<void> _fetchInitialStatus() async {
    if (_betId.isEmpty) return;
    try {
      final bet = await BetService().getBet(_betId);
      if (!mounted) return;
      setState(() {
        _status = bet['status']?.toString() ?? 'pending';
      });
    } catch (_) {}
  }

  void _subscribeToBet() {
    if (_betId.isEmpty) return;
    _subscription = BetService().subscribeToBetStatus(
      _betId,
      (status, winnerId) {
        if (!mounted) return;
        if (status != _status) {
          setState(() {
            _status = status;
          });

          if (status == 'accepted') {
            context.push(
              '/race-waiting/$_betId',
              extra: {
                'coinAmount': _coinAmount,
                'currentUserId': widget.currentUserId,
                'otherUsername': widget.otherUsername,
                'chatId': widget.chatId,
              },
            );
          }
        }
      },
    );
  }

  Color _badgeColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.greenAccent;
      case 'rejected':
        return AppColors.error;
      case 'completed':
        return AppColors.textSecondary;
      default:
        return AppColors.warning;
    }
  }

  Future<void> _acceptBet() async {
    if (_isLoading || _status != 'pending') return;
    setState(() {
      _isLoading = true;
    });
    try {
      await BetService().respondToBet(
        betId: _betId,
        accepted: true,
        responderId: widget.currentUserId,
      );
      if (!mounted) return;
      context.push(
        '/race-waiting/$_betId',
        extra: {
          'coinAmount': _coinAmount,
          'currentUserId': widget.currentUserId,
          'otherUsername': widget.otherUsername,
          'chatId': widget.chatId,
        },
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to accept bet. ${error.toString()}',
            style: const TextStyle(color: Colors.white),
          ),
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

  Future<void> _declineBet() async {
    if (_isLoading || _status != 'pending') return;
    setState(() {
      _isLoading = true;
    });
    try {
      await BetService().respondToBet(
        betId: _betId,
        accepted: false,
        responderId: widget.currentUserId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bet declined'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to decline bet. ${error.toString()}',
            style: const TextStyle(color: Colors.white),
          ),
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

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final challengerUsername = _isMine ? 'You' : widget.otherUsername;
    final actionButtonsVisible = _status == 'pending' && !_isMine;

    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: _isMine ? AppColors.accent : AppColors.primary,
            width: 1.5,
          ),
        ),
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.flag_rounded,
                  color: _isMine ? AppColors.accent : AppColors.primary,
                  size: 18.r,
                ),
                SizedBox(width: 8.w),
                Text(
                  _isMine ? 'BET CHALLENGE SENT' : 'YOU\'VE BEEN CHALLENGED!',
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: _isMine ? AppColors.accent : AppColors.primary,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: _badgeColor(_status).withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    _status.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: _badgeColor(_status),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            if (!_isMine)
              Text(
                '$challengerUsername wants to bet',
                style: const TextStyle(
                  fontFamily: 'Orbitron',
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            SizedBox(height: 14.h),
            Text(
              '$_coinAmount COINS',
              style: const TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
            SizedBox(height: 12.h),
            if (actionButtonsVisible)
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _acceptBet,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'ACCEPT',
                              style: TextStyle(
                                fontFamily: 'Orbitron',
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : _declineBet,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        backgroundColor: AppColors.bgDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                      ),
                      child: Text(
                        'DECLINE',
                        style: const TextStyle(
                          fontFamily: 'Orbitron',
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            if (!_isMine && !actionButtonsVisible)
              Padding(
                padding: EdgeInsets.only(top: 10.h),
                child: Text(
                  _status == 'pending'
                      ? 'Waiting for response...'
                      : 'Bet ${_status.toUpperCase()}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
            if (_isMine)
              Padding(
                padding: EdgeInsets.only(top: 10.h),
                child: Text(
                  _status == 'pending'
                      ? 'Waiting for response...'
                      : 'Bet ${_status.toUpperCase()}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
