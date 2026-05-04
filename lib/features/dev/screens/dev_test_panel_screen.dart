// ═══════════════════════════════════════════════
// HOW TO TEST THE FULL BET FLOW WITHOUT UNITY
// ═══════════════════════════════════════════════
// Step 1: Register 2 users on 2 devices or
//         1 device + 1 emulator
//
// Step 2: User A searches for User B and taps Message
//
// Step 3: User A taps the racing flag icon in chat
//         and sets a coin amount → taps SEND CHALLENGE
//
// Step 4: User B sees the bet bubble in chat →
//         taps ACCEPT
//
// Step 5: Both users are now on RaceWaitingScreen
//         (listening for result via Realtime)
//
// Step 6: Open this Dev Panel on a THIRD device or
//         browser → go to Active Bets
//
// Step 7: Find the bet → tap "Challenger Wins" or
//         "Opponent Wins"
//
// Step 8: Both RaceWaitingScreens automatically
//         navigate to BetResultScreen showing
//         Win or Loss with coin animation ✅
//
// Step 9: Check Appwrite Console → users collection
//         to confirm coins were transferred correctly
// ═══════════════════════════════════════════════

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/services/appwrite_service.dart';
import '../../../core/services/bet_service.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/bet_status_checker.dart';

class DevTestPanelScreen extends ConsumerStatefulWidget {
  const DevTestPanelScreen({super.key});

  @override
  ConsumerState<DevTestPanelScreen> createState() => _DevTestPanelScreenState();
}

class _DevTestPanelScreenState extends ConsumerState<DevTestPanelScreen> {
  Databases get _db => AppwriteService.instance.databases;
  final TextEditingController _amountController =
      TextEditingController(text: '100');

  bool _isLoading = true;
  bool _isProcessing = false;
  String? _errorMessage;
  List<appwrite_models.Document> _activeBets = [];
  List<appwrite_models.Document> _historyBets = [];
  List<appwrite_models.Document> _users = [];
  String? _player1Id;
  String? _player2Id;
  final Map<String, String> _usernameCache = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _loadUsers();
      await Future.wait([
        _loadActiveBets(),
        _loadHistoryBets(),
      ]);
    } catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Unable to load dev panel data. ${error.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadUsers() async {
    final result = await _db.listDocuments(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      queries: [Query.orderAsc('username')],
    );

    if (!mounted) return;
    setState(() {
      _users = result.documents;
      if (_player1Id == null && _users.isNotEmpty) {
        _player1Id = _users.first.$id;
      }
      if (_player2Id == null && _users.length > 1) {
        _player2Id = _users[1].$id;
      }
    });
  }

  Future<void> _loadActiveBets() async {
    final result = await _db.listDocuments(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      queries: [Query.equal('status', 'accepted')],
    );

    await _cacheUsernamesFromBets(result.documents);
    if (!mounted) return;
    setState(() {
      _activeBets = result.documents;
    });
  }

  Future<void> _loadHistoryBets() async {
    final result = await _db.listDocuments(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      queries: [Query.orderDesc('\$createdAt'), Query.limit(20)],
    );

    if (!mounted) return;
    setState(() {
      _historyBets = result.documents;
    });
  }

  Future<void> _cacheUsernamesFromBets(
      List<appwrite_models.Document> bets) async {
    final missingIds = <String>{};
    for (final bet in bets) {
      final challengerId = bet.data['challengerId']?.toString();
      final opponentId = bet.data['opponentId']?.toString();
      if (challengerId != null && !_usernameCache.containsKey(challengerId)) {
        missingIds.add(challengerId);
      }
      if (opponentId != null && !_usernameCache.containsKey(opponentId)) {
        missingIds.add(opponentId);
      }
    }

    for (final userId in missingIds) {
      try {
        final document = await _db.getDocument(
          databaseId: AppwriteService.databaseId,
          collectionId: AppwriteService.usersCollection,
          documentId: userId,
        );
        _usernameCache[userId] =
            document.data['username']?.toString() ?? userId;
      } catch (_) {
        _usernameCache[userId] = userId;
      }
    }
  }

  String _usernameFor(String userId) {
    return _usernameCache[userId] ?? userId;
  }

  String _shortId(String fullId) {
    return fullId.length > 8 ? fullId.substring(0, 8) : fullId;
  }

  Color _badgeColor(String status) {
    switch (status) {
      case 'accepted':
        return Colors.lightBlueAccent;
      case 'completed':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      default:
        return Colors.amber;
    }
  }

  Future<void> _resolveBet(
    appwrite_models.Document bet,
    String winnerId,
    String loserId,
    int coinAmount,
  ) async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
    });

    try {
      await BetService().setGameResult(
        betId: bet.$id,
        winnerId: winnerId,
        loserId: loserId,
        coinAmount: coinAmount,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Result set! Coins transferred. ✅'),
            backgroundColor: AppColors.success,
          ),
        );
      }

      await Future.delayed(const Duration(seconds: 1));
      await _loadData();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to set result: ${error.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _createAcceptedBet() async {
    if (_player1Id == null || _player2Id == null || _player1Id == _player2Id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select two different players'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final amount = int.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid coin amount'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      await _db.createDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.betsCollection,
        documentId: ID.unique(),
        data: {
          'challengerId': _player1Id,
          'opponentId': _player2Id,
          'coinAmount': amount,
          'status': 'accepted',
          'winnerId': null,
          'chatId': 'dev-test',
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Test bet created with accepted status'),
            backgroundColor: AppColors.primary,
          ),
        );
      }
      await _loadData();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to create test bet: ${error.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  Future<void> _addCoinsToUser(String userId) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final userDocument = await _db.getDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        documentId: userId,
      );
      final coins = (userDocument.data['coins'] is int)
          ? userDocument.data['coins'] as int
          : int.tryParse(userDocument.data['coins']?.toString() ?? '0') ?? 0;

      await _db.updateDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        documentId: userId,
        data: {
          'coins': coins + 500,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Added 500 coins to user.'),
            backgroundColor: AppColors.success,
          ),
        );
      }
      await _loadData();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to add coins: ${error.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return Scaffold(
        backgroundColor: AppColors.bgDark,
        appBar: AppBar(
          backgroundColor: AppColors.bgDark,
          title: const Text('Dev Test Panel'),
        ),
        body: const Center(
          child: Text(
            'Dev panel is available only in debug mode.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        title: const Text('Dev Test Panel'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primary,
        child: _isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 2,
                ),
              )
            : _errorMessage != null
                ? SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(16.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(18.w),
                          decoration: BoxDecoration(
                            color: AppColors.error.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Error loading dev panel',
                                style: TextStyle(
                                  fontFamily: 'Orbitron',
                                  color: AppColors.textPrimary,
                                  fontSize: 16.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 10.h),
                              Text(
                                _errorMessage!,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13.sp,
                                ),
                              ),
                              SizedBox(height: 16.h),
                              SizedBox(
                                height: 44.h,
                                child: ElevatedButton(
                                  onPressed: _loadData,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                  ),
                                  child: const Text('Retry'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(16.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(14.w),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700,
                            borderRadius: BorderRadius.circular(16.r),
                          ),
                          child: const Text(
                            'DEV ONLY — Remove before release',
                            style: TextStyle(
                              fontFamily: 'Orbitron',
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        SizedBox(height: 20.h),
                        Text(
                          'Active Bets',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        if (_activeBets.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: AppColors.bgCard,
                              borderRadius: BorderRadius.circular(18.r),
                            ),
                            child: Text(
                              'No active accepted bets found.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14.sp,
                              ),
                            ),
                          ),
                        ..._activeBets
                            .map(_buildActiveBetCard)
                            .expand((w) => [w, SizedBox(height: 12.h)]),
                        SizedBox(height: 24.h),
                        Text(
                          'All Bets History',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        ..._historyBets
                            .map(_buildHistoryRow)
                            .expand((w) => [w, SizedBox(height: 10.h)]),
                        SizedBox(height: 24.h),
                        Text(
                          'User Coin Balances',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        if (_users.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.all(18.w),
                            decoration: BoxDecoration(
                              color: AppColors.bgCard,
                              borderRadius: BorderRadius.circular(18.r),
                            ),
                            child: Text(
                              'No users found. Register a user first or refresh the panel.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 14.sp,
                              ),
                            ),
                          )
                        else
                          ..._users
                              .map(_buildUserBalanceCard)
                              .expand((w) => [w, SizedBox(height: 12.h)]),
                        SizedBox(height: 24.h),
                        Text(
                          'Manual Bet Creator',
                          style: TextStyle(
                            fontFamily: 'Orbitron',
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Container(
                          padding: EdgeInsets.all(16.w),
                          decoration: BoxDecoration(
                            color: AppColors.bgCard,
                            borderRadius: BorderRadius.circular(18.r),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildPlayerDropdown('Player 1', _player1Id,
                                  (value) {
                                if (value != null) {
                                  setState(() {
                                    _player1Id = value;
                                  });
                                }
                              }),
                              SizedBox(height: 14.h),
                              _buildPlayerDropdown('Player 2', _player2Id,
                                  (value) {
                                if (value != null) {
                                  setState(() {
                                    _player2Id = value;
                                  });
                                }
                              }),
                              SizedBox(height: 14.h),
                              TextField(
                                controller: _amountController,
                                keyboardType: TextInputType.number,
                                style: const TextStyle(color: Colors.white),
                                decoration: InputDecoration(
                                  labelText: 'Coin Amount',
                                  labelStyle:
                                      TextStyle(color: AppColors.textSecondary),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14.r),
                                    borderSide:
                                        BorderSide(color: AppColors.bgSurface),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14.r),
                                    borderSide:
                                        BorderSide(color: AppColors.accent),
                                  ),
                                  fillColor: AppColors.bgSurface,
                                  filled: true,
                                ),
                              ),
                              SizedBox(height: 18.h),
                              SizedBox(
                                height: 48.h,
                                child: ElevatedButton(
                                  onPressed:
                                      _isProcessing ? null : _createAcceptedBet,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.accent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14.r),
                                    ),
                                  ),
                                  child: _isProcessing
                                      ? const CircularProgressIndicator(
                                          color: Colors.black)
                                      : const Text(
                                          'Create Test Bet',
                                          style: TextStyle(
                                            fontFamily: 'Orbitron',
                                            color: Colors.black,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 24.h),
                        const BetStatusChecker(),
                        SizedBox(height: 28.h),
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildActiveBetCard(appwrite_models.Document bet) {
    final challengerId = bet.data['challengerId']?.toString() ?? '';
    final opponentId = bet.data['opponentId']?.toString() ?? '';
    final coinAmount =
        int.tryParse(bet.data['coinAmount']?.toString() ?? '0') ?? 0;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bet ${_shortId(bet.$id)}',
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: Colors.lightBlueAccent.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  'ACCEPTED',
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    color: Colors.lightBlueAccent,
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Text(
            'Challenger: ${_usernameFor(challengerId)}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13.sp),
          ),
          SizedBox(height: 6.h),
          Text(
            'Opponent: ${_usernameFor(opponentId)}',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13.sp),
          ),
          SizedBox(height: 10.h),
          Text(
            '$coinAmount COINS',
            style: TextStyle(
              fontFamily: 'Orbitron',
              fontSize: 20.sp,
              fontWeight: FontWeight.w700,
              color: AppColors.accent,
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _isProcessing
                      ? null
                      : () => _resolveBet(
                            bet,
                            challengerId,
                            opponentId,
                            coinAmount,
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                  ),
                  child: const Text(
                    '🏆 Challenger Wins',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isProcessing
                      ? null
                      : () => _resolveBet(
                            bet,
                            opponentId,
                            challengerId,
                            coinAmount,
                          ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.lightBlueAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                  ),
                  child: const Text(
                    '🏆 Opponent Wins',
                    style: TextStyle(
                      fontFamily: 'Orbitron',
                      color: Colors.black,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryRow(appwrite_models.Document bet) {
    final challengerId = bet.data['challengerId']?.toString() ?? '';
    final opponentId = bet.data['opponentId']?.toString() ?? '';
    final coinAmount =
        int.tryParse(bet.data['coinAmount']?.toString() ?? '0') ?? 0;
    final status = bet.data['status']?.toString() ?? 'pending';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bet ${_shortId(bet.$id)}',
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    color: AppColors.textPrimary,
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  '${_usernameFor(challengerId)} vs ${_usernameFor(opponentId)}',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 12.sp),
                ),
                SizedBox(height: 4.h),
                Text(
                  '$coinAmount COINS',
                  style: TextStyle(color: AppColors.accent, fontSize: 12.sp),
                ),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
            decoration: BoxDecoration(
              color: _badgeColor(status).withOpacity(0.18),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                fontFamily: 'Orbitron',
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: _badgeColor(status),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserBalanceCard(appwrite_models.Document user) {
    final username = user.data['username']?.toString() ?? 'Unknown';
    final coins = int.tryParse(user.data['coins']?.toString() ?? '0') ?? 0;
    final wins = int.tryParse(user.data['wins']?.toString() ?? '0') ?? 0;
    final losses = int.tryParse(user.data['losses']?.toString() ?? '0') ?? 0;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Row(
        children: [
          Container(
            width: 46.w,
            height: 46.w,
            decoration: BoxDecoration(
              color: AppColors.bgSurface,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                username.isNotEmpty ? username[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontFamily: 'Orbitron',
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  username,
                  style: TextStyle(
                    fontFamily: 'Orbitron',
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  '$coins coins • $wins W • $losses L',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 12.sp),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 40.h,
            child: OutlinedButton(
              onPressed: _isProcessing ? null : () => _addCoinsToUser(user.$id),
              style: OutlinedButton.styleFrom(
                minimumSize: Size(0, 40.h),
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                side: BorderSide(color: AppColors.primary.withOpacity(0.7)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: const Text(
                '+ Add 500 Coins',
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
    );
  }

  Widget _buildPlayerDropdown(
    String label,
    String? selectedId,
    void Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Orbitron',
            color: AppColors.textSecondary,
            fontSize: 13.sp,
          ),
        ),
        SizedBox(height: 8.h),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.bgSurface,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: AppColors.bgElevated),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedId,
                isExpanded: true,
                dropdownColor: AppColors.bgCard,
                items: _users
                    .map(
                      (user) => DropdownMenuItem<String>(
                        value: user.$id,
                        child: Text(
                          user.data['username']?.toString() ?? user.$id,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onChanged,
                iconEnabledColor: AppColors.accent,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
