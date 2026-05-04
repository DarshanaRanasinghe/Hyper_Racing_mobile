import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import '../../../models/home_models.dart';
import 'appwrite_service.dart';

/// Service for fetching home screen data from Appwrite
class HomeService {
  final Databases _db = AppwriteService.instance.databases;

  /// Fetch user profile from users collection
  Future<UserProfile> getUserProfile(String userId) async {
    try {
      final doc = await _db.getDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        documentId: userId,
      );

      return UserProfile.fromAppwrite(doc.data);
    } catch (e) {
      throw Exception('Failed to fetch user profile: $e');
    }
  }

  /// Fetch active challenges (pending or accepted bets) where user is involved
  Future<List<ActiveChallenge>> getActiveChallenges(String userId) async {
    try {
      final List<ActiveChallenge> challenges = [];

      // Query 1: User is challenger
      final challengerBets = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.betsCollection,
        queries: [
          Query.equal('challengerId', userId),
          Query.notEqual('status', 'completed'),
          Query.notEqual('status', 'rejected'),
        ],
      );

      // Query 2: User is opponent
      final opponentBets = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.betsCollection,
        queries: [
          Query.equal('opponentId', userId),
          Query.notEqual('status', 'completed'),
          Query.notEqual('status', 'rejected'),
        ],
      );

      // Process challenger bets (user sent the challenge)
      for (final bet in challengerBets.documents) {
        final betData = bet.data;
        try {
          // Fetch opponent user profile
          final opponentProfile = await getUserProfile(betData['opponentId']);

          challenges.add(ActiveChallenge.fromAppwrite(
            betData,
            true,
            opponentProfile.username,
            opponentProfile.avatarColor,
            betData['opponentId'],
          ));
        } catch (e) {
          // Skip if opponent profile not found
          continue;
        }
      }

      // Process opponent bets (user received the challenge)
      for (final bet in opponentBets.documents) {
        final betData = bet.data;
        try {
          // Fetch challenger user profile
          final challengerProfile =
              await getUserProfile(betData['challengerId']);

          challenges.add(ActiveChallenge.fromAppwrite(
            betData,
            false,
            challengerProfile.username,
            challengerProfile.avatarColor,
            betData['challengerId'],
          ));
        } catch (e) {
          // Skip if challenger profile not found
          continue;
        }
      }

      return challenges;
    } catch (e) {
      throw Exception('Failed to fetch active challenges: $e');
    }
  }

  /// Fetch recent completed race results
  Future<List<RaceResult>> getRecentRaceResults(
    String userId, {
    int limit = 5,
  }) async {
    try {
      final List<RaceResult> results = [];

      // Query 1: User is challenger in completed bets
      final completedAsChallenger = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.betsCollection,
        queries: [
          Query.equal('challengerId', userId),
          Query.equal('status', 'completed'),
          Query.orderDesc('completedAt'),
          Query.limit(limit),
        ],
      );

      // Query 2: User is opponent in completed bets
      final completedAsOpponent = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.betsCollection,
        queries: [
          Query.equal('opponentId', userId),
          Query.equal('status', 'completed'),
          Query.orderDesc('completedAt'),
          Query.limit(limit),
        ],
      );

      // Process completed bets as challenger
      for (final bet in completedAsChallenger.documents) {
        final betData = bet.data;
        try {
          final opponentProfile = await getUserProfile(betData['opponentId']);
          final isWin = betData['winnerId'] == userId;

          results.add(RaceResult.fromAppwrite(
            betData,
            isWin,
            opponentProfile.username,
            opponentProfile.avatarColor,
          ));
        } catch (e) {
          continue;
        }
      }

      // Process completed bets as opponent
      for (final bet in completedAsOpponent.documents) {
        final betData = bet.data;
        try {
          final challengerProfile =
              await getUserProfile(betData['challengerId']);
          final isWin = betData['winnerId'] == userId;

          results.add(RaceResult.fromAppwrite(
            betData,
            isWin,
            challengerProfile.username,
            challengerProfile.avatarColor,
          ));
        } catch (e) {
          continue;
        }
      }

      // Sort by completedAt descending and take top limit
      results.sort((a, b) => b.completedAt.compareTo(a.completedAt));
      return results.take(limit).toList();
    } catch (e) {
      throw Exception('Failed to fetch recent race results: $e');
    }
  }

  /// Fetch leaderboard (top users by wins)
  Future<List<LeaderboardEntry>> getLeaderboard({
    int limit = 3,
  }) async {
    try {
      final leaderboardDocs = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        queries: [
          Query.orderDesc('wins'),
          Query.limit(limit),
        ],
      );

      List<LeaderboardEntry> leaderboard = [];
      int rank = 1;

      for (final doc in leaderboardDocs.documents) {
        leaderboard.add(LeaderboardEntry.fromAppwrite(doc.data, rank));
        rank++;
      }

      return leaderboard;
    } catch (e) {
      throw Exception('Failed to fetch leaderboard: $e');
    }
  }

  /// Fetch all leaderboard entries (no limit)
  Future<List<LeaderboardEntry>> getFullLeaderboard({
    int limit = 50,
  }) async {
    try {
      final leaderboardDocs = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        queries: [
          Query.orderDesc('wins'),
          Query.limit(limit),
        ],
      );

      List<LeaderboardEntry> leaderboard = [];
      int rank = 1;

      for (final doc in leaderboardDocs.documents) {
        leaderboard.add(LeaderboardEntry.fromAppwrite(doc.data, rank));
        rank++;
      }

      return leaderboard;
    } catch (e) {
      throw Exception('Failed to fetch full leaderboard: $e');
    }
  }

  /// Fetch recent chats for user
  Future<List<RecentChat>> getRecentChats(
    String userId, {
    int limit = 3,
  }) async {
    try {
      // Query chats where user is a participant
      final chatDocs = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.chatsCollection,
        queries: [
          Query.search('participants', userId),
          Query.orderDesc('lastMessageTime'),
          Query.limit(limit),
        ],
      );

      List<RecentChat> chats = [];

      for (final chatDoc in chatDocs.documents) {
        final chatData = chatDoc.data;
        try {
          // Get the other participant ID
          final participants =
              List<String>.from(chatData['participants'] ?? []);
          final otherUserId = participants.firstWhere(
            (p) => p != userId,
            orElse: () => '',
          );

          if (otherUserId.isEmpty) continue;

          // Fetch other user's profile
          final otherProfile = await getUserProfile(otherUserId);

          chats.add(RecentChat.fromAppwrite(
            chatData,
            otherUserId,
            otherProfile.username,
            otherProfile.avatarColor,
            otherProfile.avatarUrl,
          ));
        } catch (e) {
          continue;
        }
      }

      return chats;
    } catch (e) {
      throw Exception('Failed to fetch recent chats: $e');
    }
  }

  /// Fetch all home screen data in parallel
  /// This is the main method that loads everything efficiently
  Future<HomeData> getHomeStats(String userId) async {
    try {
      // Fetch all data in parallel
      final results = await Future.wait([
        getUserProfile(userId),
        getActiveChallenges(userId),
        getRecentRaceResults(userId, limit: 5),
        getLeaderboard(limit: 3),
        getRecentChats(userId, limit: 3),
      ]);

      return HomeData(
        profile: results[0] as UserProfile,
        activeChallenges: results[1] as List<ActiveChallenge>,
        recentResults: results[2] as List<RaceResult>,
        leaderboard: results[3] as List<LeaderboardEntry>,
        recentChats: results[4] as List<RecentChat>,
      );
    } catch (e) {
      throw Exception('Failed to fetch home stats: $e');
    }
  }
}
