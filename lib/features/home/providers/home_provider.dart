import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/home_service.dart';
import '../../../models/home_models.dart';
import '../../auth/providers/auth_provider.dart';

/// Provider for HomeService singleton
final homeServiceProvider = Provider<HomeService>((ref) {
  return HomeService();
});

/// Provider for complete home data
/// Fetches all home screen data from Appwrite
final homeDataProvider = FutureProvider<HomeData>((ref) async {
  // Get current user ID
  final authState = ref.watch(authProvider);

  // Return error if user is not authenticated
  final user = authState.whenData((data) => data);
  if (user.hasError || user.value == null) {
    throw Exception('User not authenticated');
  }

  final userId = user.value!.$id;

  // Fetch all home stats
  final homeService = ref.watch(homeServiceProvider);
  return await homeService.getHomeStats(userId);
});

/// Provider for just user profile (quick access)
final userProfileProvider = FutureProvider<UserProfile>((ref) async {
  final authState = ref.watch(authProvider);

  final user = authState.whenData((data) => data);
  if (user.hasError || user.value == null) {
    throw Exception('User not authenticated');
  }

  final userId = user.value!.$id;
  final homeService = ref.watch(homeServiceProvider);
  return await homeService.getUserProfile(userId);
});

/// Notifier for managing home data state
class HomeNotifier extends StateNotifier<AsyncValue<HomeData>> {
  final HomeService _homeService;
  final String _userId;

  HomeNotifier(this._homeService, this._userId)
      : super(const AsyncValue.loading()) {
    _init();
  }

  /// Initialize by fetching home data
  Future<void> _init() async {
    try {
      state = const AsyncValue.loading();
      final data = await _homeService.getHomeStats(_userId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Manually refresh all home data
  Future<void> refresh() async {
    try {
      state = const AsyncValue.loading();
      final data = await _homeService.getHomeStats(_userId);
      state = AsyncValue.data(data);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Update coin amount locally (without full refetch)
  /// Used when coins update after a bet completes
  void updateCoinsLocally(int newCoins) {
    state.whenData((data) {
      final updatedProfile = data.profile.copyWith(coins: newCoins);
      final updatedData = HomeData(
        profile: updatedProfile,
        activeChallenges: data.activeChallenges,
        recentResults: data.recentResults,
        leaderboard: data.leaderboard,
        recentChats: data.recentChats,
      );
      state = AsyncValue.data(updatedData);
    });
  }

  /// Update active challenges locally
  void updateActiveChallenges(List<ActiveChallenge> challenges) {
    state.whenData((data) {
      final updatedData = HomeData(
        profile: data.profile,
        activeChallenges: challenges,
        recentResults: data.recentResults,
        leaderboard: data.leaderboard,
        recentChats: data.recentChats,
      );
      state = AsyncValue.data(updatedData);
    });
  }

  /// Update recent results locally
  void updateRecentResults(List<RaceResult> results) {
    state.whenData((data) {
      final updatedData = HomeData(
        profile: data.profile,
        activeChallenges: data.activeChallenges,
        recentResults: results,
        leaderboard: data.leaderboard,
        recentChats: data.recentChats,
      );
      state = AsyncValue.data(updatedData);
    });
  }

  /// Update leaderboard locally
  void updateLeaderboard(List<LeaderboardEntry> leaderboard) {
    state.whenData((data) {
      final updatedData = HomeData(
        profile: data.profile,
        activeChallenges: data.activeChallenges,
        recentResults: data.recentResults,
        leaderboard: leaderboard,
        recentChats: data.recentChats,
      );
      state = AsyncValue.data(updatedData);
    });
  }
}

/// StateNotifierProvider for home data with notifier support
final homeProvider =
    StateNotifierProvider<HomeNotifier, AsyncValue<HomeData>>((ref) {
  final authState = ref.watch(authProvider);
  final homeService = ref.watch(homeServiceProvider);

  String userId = '';
  authState.whenData((user) {
    if (user != null) {
      userId = user.$id;
    }
  });

  return HomeNotifier(homeService, userId);
});

/// Provider for recent chats only
final recentChatsProvider = FutureProvider<List<RecentChat>>((ref) async {
  final authState = ref.watch(authProvider);

  final user = authState.whenData((data) => data);
  if (user.hasError || user.value == null) {
    throw Exception('User not authenticated');
  }

  final userId = user.value!.$id;
  final homeService = ref.watch(homeServiceProvider);
  return await homeService.getRecentChats(userId, limit: 3);
});

/// Provider for leaderboard
final leaderboardProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  final homeService = ref.watch(homeServiceProvider);
  return await homeService.getFullLeaderboard(limit: 50);
});

/// Provider for user's rank in leaderboard
final userRankProvider = FutureProvider<int?>((ref) async {
  final authState = ref.watch(authProvider);

  final user = authState.whenData((data) => data);
  if (user.hasError || user.value == null) {
    return null;
  }

  final userId = user.value!.$id;
  final leaderboard = await ref.watch(leaderboardProvider.future);

  // Find user rank
  for (var entry in leaderboard) {
    if (entry.userId == userId) {
      return entry.rank;
    }
  }

  // If not in top 50, return null (will need to search for exact rank)
  return null;
});
