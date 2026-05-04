import 'dart:async';

import 'package:appwrite/appwrite.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/bet_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/providers/auth_provider.dart';

class BetWaitingScreen extends ConsumerStatefulWidget {
  final String betId;
  final int coinAmount;
  final String otherUsername;
  final String chatId;

  const BetWaitingScreen({
    super.key,
    required this.betId,
    required this.coinAmount,
    required this.otherUsername,
    required this.chatId,
  });

  @override
  ConsumerState<BetWaitingScreen> createState() => _BetWaitingScreenState();
}

class _BetWaitingScreenState extends ConsumerState<BetWaitingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final RealtimeSubscription _subscription;
  String _status = 'pending';
  bool _isProcessingCancel = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: Curves.easeInOut,
      ),
    );
    _pulseController.repeat(reverse: true);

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
      setState(() {
        _status = bet['status']?.toString() ?? 'pending';
      });
    } catch (_) {}
  }

  void _handleStatusUpdate(String status, String? winnerId) {
    if (!mounted || status == _status) return;

    setState(() {
      _status = status;
    });

    if (status == 'accepted') {
      final currentUser = ref.read(authProvider).value;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Opponent accepted! Race starting... 🏎️'),
          backgroundColor: AppColors.primary,
        ),
      );

      final currentUserId = currentUser?.$id ?? '';
      context.pushReplacement(
        '/race-waiting/${widget.betId}',
        extra: {
          'coinAmount': widget.coinAmount,
          'currentUserId': currentUserId,
          'otherUsername': widget.otherUsername,
          'chatId': widget.chatId,
        },
      );
    } else if (status == 'rejected') {
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            backgroundColor: AppColors.bgCard,
            title: const Text(
              'Bet Rejected',
              style: TextStyle(
                fontFamily: 'Orbitron',
                color: Colors.white,
              ),
            ),
            content: Text(
              '${widget.otherUsername} declined the challenge.',
              style: const TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: const Text(
                  'OK',
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
            ],
          );
        },
      );
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _subscription.close();
    super.dispose();
  }

  Future<void> _cancelBet() async {
    if (_isProcessingCancel) return;
    final currentUser = ref.read(authProvider).value;
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to cancel bet without authentication.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isProcessingCancel = true;
    });

    try {
      await BetService().respondToBet(
        betId: widget.betId,
        accepted: false,
        responderId: currentUser.$id,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to cancel bet. ${error.toString()}',
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingCancel = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Stack(
        children: [
          CustomPaint(
            size: Size(
              MediaQuery.of(context).size.width,
              MediaQuery.of(context).size.height,
            ),
            painter: _GridPainter(),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.w),
              child: Column(
                children: [
                  const SizedBox(height: 24),
                  ScaleTransition(
                    scale: _pulseAnimation,
                    child: Container(
                      width: 120.w,
                      height: 120.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [AppColors.accent, Color(0x00FFD600)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withOpacity(0.25),
                            blurRadius: 20,
                            spreadRadius: 6,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.currency_bitcoin_rounded,
                          color: AppColors.accent,
                          size: 80,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'CHALLENGE SENT!',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Waiting for ${widget.otherUsername} to respond...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    '⚡ ${widget.coinAmount} COINS',
                    style: const TextStyle(
                      fontFamily: 'Orbitron',
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'ON THE LINE',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      letterSpacing: 3,
                    ),
                  ),
                  const Spacer(),
                  _WaitingDots(),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _isProcessingCancel ? null : _cancelBet,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        padding: EdgeInsets.symmetric(vertical: 16.h),
                      ),
                      child: _isProcessingCancel
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                color: AppColors.primary,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'CANCEL BET',
                              style: TextStyle(
                                fontFamily: 'Orbitron',
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WaitingDots extends StatefulWidget {
  @override
  State<_WaitingDots> createState() => _WaitingDotsState();
}

class _WaitingDotsState extends State<_WaitingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (index) {
          return AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final progress = (_controller.value + index * 0.2) % 1.0;
              final scale = 0.6 +
                  (progress < 0.5 ? progress * 0.8 : (1 - progress) * 0.8);
              return Transform.scale(
                scale: scale,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primary,
                  ),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1A1A2E).withOpacity(0.6)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    const spacing = 40.0;

    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    final perspPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.07)
      ..strokeWidth = 1;

    final cx = size.width / 2;
    final cy = size.height / 2;

    for (double x = 0; x < size.width; x += spacing * 2) {
      canvas.drawLine(Offset(x, size.height), Offset(cx, cy), perspPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
