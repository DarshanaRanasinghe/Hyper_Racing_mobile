import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../providers/search_provider.dart';
import '../../chat/providers/chat_provider.dart';
import '../widgets/player_profile_sheet.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with TickerProviderStateMixin {
  final _searchController = TextEditingController();
  Timer? _debounce;
  late final AnimationController _shimmerController;
  late final Animation<double> _shimmerAnimation;
  String? _loadingChatUserId;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _shimmerAnimation = Tween<double>(begin: 0.22, end: 0.55).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    _shimmerController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      ref.read(searchQueryProvider.notifier).state = value;
    });
  }

  Future<void> _handleMessageTap({
    required String userId,
    required String username,
    required String avatarColor,
    required String? avatarUrl,
    required String currentUserId,
  }) async {
    if (userId == currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('You cannot start a chat with yourself.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() {
      _loadingChatUserId = userId;
    });

    try {
      final chatService = ref.read(chatServiceProvider);
      final chatId = await chatService.getOrCreateChat(
        currentUserId,
        userId,
      );

      await context.push(
        '/chat/$chatId',
        extra: {
          'otherUserId': userId,
          'otherUsername': username,
          'otherAvatarColor': avatarColor,
          'otherAvatarUrl': avatarUrl ?? '',
        },
      );
    } catch (error, stackTrace) {
      debugPrint('Chat start error: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not start chat: ${error.toString()}'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _loadingChatUserId = null;
      });
    }
  }

  void _showPlayerProfileSheet({
    required String userId,
    required String username,
    required String avatarColor,
    required String? avatarUrl,
    required int wins,
    required int losses,
    required int coins,
    required double winRate,
    required String bio,
  }) {
    final authState = ref.read(authProvider);
    final currentUser = authState.value;
    final isSelf = currentUser != null && currentUser.$id == userId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return PlayerProfileSheet(
          userId: userId,
          username: username,
          avatarColor: avatarColor,
          avatarUrl: avatarUrl,
          wins: wins,
          losses: losses,
          coins: coins,
          winRate: winRate,
          bio: bio,
          isSelf: isSelf,
          onMessage: () {
            Navigator.of(context).pop();
            if (currentUser != null) {
              _handleMessageTap(
                userId: userId,
                username: username,
                avatarColor: avatarColor,
                avatarUrl: avatarUrl,
                currentUserId: currentUser.$id,
              );
            }
          },
          onViewFullProfile: () {
            Navigator.of(context).pop();
            context.push('/player/$userId');
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(searchQueryProvider).trim();
    final searchAsync = ref.watch(searchResultsProvider);
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        title: const Text('SEARCH PLAYERS'),
        centerTitle: true,
      ),
      body: Padding(
        padding: EdgeInsets.all(16.r),
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: const TextStyle(color: AppColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Enter player name...',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                  size: 20.r,
                ),
                filled: true,
                fillColor: AppColors.bgSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.w,
                  vertical: 14.h,
                ),
              ),
            ),
            SizedBox(height: 24.h),
            Expanded(
              child: authState.when(
                data: (currentUser) {
                  if (currentUser == null) {
                    return _buildError(context, 'Authentication required.');
                  }

                  if (query.isEmpty) {
                    return _buildEmptyQueryState();
                  }

                  return searchAsync.when(
                    loading: _buildLoadingShimmer,
                    error: (error, stackTrace) =>
                        _buildError(context, error.toString()),
                    data: (results) {
                      if (results.isEmpty) {
                        return _buildNoResults();
                      }
                      return ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: results.length,
                        separatorBuilder: (context, index) =>
                            SizedBox(height: 12.h),
                        itemBuilder: (context, index) {
                          final user =
                              results[index].data as Map<String, dynamic>;
                          final userId = results[index].$id;
                          final username =
                              user['username']?.toString() ?? 'Racer';
                          final wins =
                              int.tryParse(user['wins']?.toString() ?? '') ?? 0;
                          final losses =
                              int.tryParse(user['losses']?.toString() ?? '') ??
                                  0;
                          final coins =
                              int.tryParse(user['coins']?.toString() ?? '') ??
                                  0;
                          final bio = user['bio']?.toString() ?? '';
                          final avatarUrl = user['avatarUrl']?.toString();
                          final avatarColor =
                              user['avatarColor']?.toString() ?? 'FF0000';
                          final buttonLoading = _loadingChatUserId == userId;
                          final isSelf = userId == currentUser.$id;

                          return GestureDetector(
                            onLongPress: () {
                              _showPlayerProfileSheet(
                                userId: userId,
                                username: username,
                                avatarColor: avatarColor,
                                avatarUrl: avatarUrl,
                                wins: wins,
                                losses: losses,
                                coins: coins,
                                winRate: _buildWinRate(wins, losses),
                                bio: bio,
                              );
                            },
                            child: Container(
                              padding: EdgeInsets.all(16.w),
                              decoration: BoxDecoration(
                                color: AppColors.bgCard,
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: AppColors.bgElevated,
                                  width: 1,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.12),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 6.w,
                                    height: 80.h,
                                    decoration: BoxDecoration(
                                      color: _parseAvatarColor(avatarColor),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  _buildAvatar(
                                      avatarUrl, avatarColor, username),
                                  SizedBox(width: 12.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          username,
                                          style: TextStyle(
                                            fontFamily: 'Orbitron',
                                            fontSize: 14.sp,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        SizedBox(height: 8.h),
                                        Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(
                                                text: '⚡ ${wins}W ',
                                                style: TextStyle(
                                                  fontSize: 12.sp,
                                                  color: AppColors.success,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              TextSpan(
                                                text: '  💀 ${losses}L',
                                                style: TextStyle(
                                                  fontSize: 12.sp,
                                                  color: AppColors.error,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  SizedBox(
                                    width: 100.w,
                                    height: 40.h,
                                    child: ElevatedButton(
                                      onPressed: buttonLoading || isSelf
                                          ? null
                                          : () => _handleMessageTap(
                                                userId: userId,
                                                username: username,
                                                avatarColor: avatarColor,
                                                avatarUrl: avatarUrl,
                                                currentUserId: currentUser.$id,
                                              ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(14.r),
                                        ),
                                        padding: EdgeInsets.zero,
                                      ),
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          gradient: isSelf
                                              ? const LinearGradient(
                                                  colors: [
                                                    AppColors.bgElevated,
                                                    AppColors.bgCard,
                                                  ],
                                                )
                                              : AppColors.primaryGradient,
                                          borderRadius:
                                              BorderRadius.circular(14.r),
                                        ),
                                        child: Center(
                                          child: buttonLoading
                                              ? const SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    color: Colors.white,
                                                    strokeWidth: 2,
                                                  ),
                                                )
                                              : Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      isSelf
                                                          ? Icons.person_outline
                                                          : Icons
                                                              .chat_bubble_outline,
                                                      size: 14.r,
                                                      color: Colors.white,
                                                    ),
                                                    SizedBox(width: 6.w),
                                                    Text(
                                                      isSelf
                                                          ? 'YOU'
                                                          : 'MESSAGE',
                                                      style: TextStyle(
                                                        fontFamily: 'Orbitron',
                                                        fontSize: 10.sp,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white,
                                                        letterSpacing: 0.8,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
                error: (error, stackTrace) =>
                    _buildError(context, error.toString()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return AnimatedBuilder(
      animation: _shimmerAnimation,
      builder: (context, child) {
        final opacity = _shimmerAnimation.value;
        return ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: 3,
          separatorBuilder: (context, index) => SizedBox(height: 12.h),
          itemBuilder: (context, index) {
            return Opacity(
              opacity: opacity,
              child: Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: AppColors.bgCard,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(
                    color: AppColors.bgElevated,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6.w,
                      height: 80.h,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Container(
                      width: 56.w,
                      height: 56.w,
                      decoration: BoxDecoration(
                        color: AppColors.bgElevated,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 120.w,
                            height: 18.h,
                            color: AppColors.bgElevated,
                          ),
                          SizedBox(height: 10.h),
                          Container(
                            width: 90.w,
                            height: 14.h,
                            color: AppColors.bgElevated,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Container(
                      width: 100.w,
                      height: 40.h,
                      decoration: BoxDecoration(
                        color: AppColors.bgElevated,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmptyQueryState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.videogame_asset_outlined,
            size: 72.r,
            color: AppColors.textMuted.withOpacity(0.6),
          ),
          SizedBox(height: 18.h),
          Text(
            'Search players by username',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 14.sp,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 72.r,
            color: AppColors.textMuted.withOpacity(0.6),
          ),
          SizedBox(height: 18.h),
          Text(
            'No players found',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 14.sp,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 14.h),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              onPressed: () {
                ref.invalidate(searchResultsProvider);
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(String? avatarUrl, String avatarColor, String username) {
    final color = _parseAvatarColor(avatarColor);
    if (avatarUrl != null && avatarUrl.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl,
          width: 56.w,
          height: 56.w,
          fit: BoxFit.cover,
          errorWidget: (context, url, error) =>
              _fallbackAvatar(color, username),
        ),
      );
    }

    return _fallbackAvatar(color, username);
  }

  Widget _fallbackAvatar(Color color, String username) {
    return Container(
      width: 56.w,
      height: 56.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.25),
      ),
      child: Center(
        child: Text(
          username.isEmpty ? 'R' : username.substring(0, 1).toUpperCase(),
          style: TextStyle(
            fontFamily: 'Orbitron',
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ),
    );
  }

  Color _parseAvatarColor(String raw) {
    final value = raw.replaceAll('#', '');
    if (value.length == 6) {
      return Color(int.parse('0xFF$value'));
    }
    return Color(int.parse('0x$value'));
  }

  double _buildWinRate(int wins, int losses) {
    final total = wins + losses;
    if (total == 0) return 0;
    return (wins / total) * 100;
  }
}
