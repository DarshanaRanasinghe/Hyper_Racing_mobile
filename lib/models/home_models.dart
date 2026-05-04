import 'package:intl/intl.dart';

/// User profile information fetched from Appwrite
class UserProfile {
  final String userId;
  final String username;
  final String email;
  final String avatarColor;
  final String? avatarUrl;
  final int coins;
  final int wins;
  final int losses;
  final String? bio;

  UserProfile({
    required this.userId,
    required this.username,
    required this.email,
    required this.avatarColor,
    this.avatarUrl,
    required this.coins,
    required this.wins,
    required this.losses,
    this.bio,
  });

  /// Calculate win rate as percentage
  double get winRate {
    final total = wins + losses;
    if (total == 0) return 0.0;
    return (wins / total) * 100;
  }

  /// Return formatted win rate string
  String get winRateFormatted => '${winRate.toStringAsFixed(1)}%';

  /// Create UserProfile from Appwrite document
  factory UserProfile.fromAppwrite(Map<String, dynamic> data) {
    return UserProfile(
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      email: data['email'] ?? '',
      avatarColor: data['avatarColor'] ?? 'FF0A0A0F',
      avatarUrl: data['avatarUrl'],
      coins: data['coins'] ?? 0,
      wins: data['wins'] ?? 0,
      losses: data['losses'] ?? 0,
      bio: data['bio'],
    );
  }

  /// Copy with method for local updates
  UserProfile copyWith({
    String? userId,
    String? username,
    String? email,
    String? avatarColor,
    String? avatarUrl,
    int? coins,
    int? wins,
    int? losses,
    String? bio,
  }) {
    return UserProfile(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarColor: avatarColor ?? this.avatarColor,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      coins: coins ?? this.coins,
      wins: wins ?? this.wins,
      losses: losses ?? this.losses,
      bio: bio ?? this.bio,
    );
  }

  @override
  String toString() => 'UserProfile(userId: $userId, username: $username)';
}

/// Race result information (completed bet)
class RaceResult {
  final String betId;
  final String opponentUsername;
  final String opponentAvatarColor;
  final int coinAmount;
  final bool isWin;
  final DateTime completedAt;

  RaceResult({
    required this.betId,
    required this.opponentUsername,
    required this.opponentAvatarColor,
    required this.coinAmount,
    required this.isWin,
    required this.completedAt,
  });

  /// Coin change: positive if win, negative if loss
  int get coinChange => isWin ? coinAmount : -coinAmount;

  /// Format completed time (e.g., "2m ago", "1h ago", "Yesterday")
  String get formattedTime {
    final now = DateTime.now();
    final difference = now.difference(completedAt);

    if (difference.inSeconds < 60) {
      return 'now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d').format(completedAt);
    }
  }

  /// Create RaceResult from Appwrite document
  factory RaceResult.fromAppwrite(
    Map<String, dynamic> data,
    bool isWin,
    String opponentUsername,
    String opponentAvatarColor,
  ) {
    return RaceResult(
      betId: data['\$id'] ?? '',
      opponentUsername: opponentUsername,
      opponentAvatarColor: opponentAvatarColor,
      coinAmount: data['coinAmount'] ?? 0,
      isWin: isWin,
      completedAt: DateTime.parse(
          data['completedAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  @override
  String toString() =>
      'RaceResult(vs: $opponentUsername, coins: $coinAmount, win: $isWin)';
}

/// Leaderboard entry
class LeaderboardEntry {
  final int rank;
  final String userId;
  final String username;
  final String avatarColor;
  final String? avatarUrl;
  final int wins;
  final int losses;
  final int coins;

  LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.username,
    required this.avatarColor,
    this.avatarUrl,
    required this.wins,
    required this.losses,
    required this.coins,
  });

  /// Calculate win rate
  double get winRate {
    final total = wins + losses;
    if (total == 0) return 0.0;
    return (wins / total) * 100;
  }

  /// Return formatted win rate
  String get winRateFormatted => '${winRate.toStringAsFixed(1)}%';

  /// Create from Appwrite document
  factory LeaderboardEntry.fromAppwrite(Map<String, dynamic> data, int rank) {
    return LeaderboardEntry(
      rank: rank,
      userId: data['userId'] ?? '',
      username: data['username'] ?? '',
      avatarColor: data['avatarColor'] ?? 'FF0A0A0F',
      avatarUrl: data['avatarUrl'],
      wins: data['wins'] ?? 0,
      losses: data['losses'] ?? 0,
      coins: data['coins'] ?? 0,
    );
  }

  @override
  String toString() => 'LeaderboardEntry(#$rank: $username, wins: $wins)';
}

/// Recent chat information
class RecentChat {
  final String chatId;
  final String otherUserId;
  final String otherUsername;
  final String otherAvatarColor;
  final String? otherAvatarUrl;
  final String lastMessage;
  final DateTime? lastMessageTime;

  RecentChat({
    required this.chatId,
    required this.otherUserId,
    required this.otherUsername,
    required this.otherAvatarColor,
    this.otherAvatarUrl,
    required this.lastMessage,
    this.lastMessageTime,
  });

  /// Format last message time
  String get formattedTime {
    if (lastMessageTime == null) return '';

    final now = DateTime.now();
    final difference = now.difference(lastMessageTime!);

    if (difference.inSeconds < 60) {
      return 'now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d';
    } else {
      return DateFormat('MMM d').format(lastMessageTime!);
    }
  }

  /// Create from Appwrite document
  factory RecentChat.fromAppwrite(
    Map<String, dynamic> chatData,
    String otherUserId,
    String otherUsername,
    String otherAvatarColor,
    String? otherAvatarUrl,
  ) {
    final lastMessageTime = chatData['lastMessageTime'] != null
        ? DateTime.parse(chatData['lastMessageTime'] as String)
        : null;

    return RecentChat(
      chatId: chatData['\$id'] ?? '',
      otherUserId: otherUserId,
      otherUsername: otherUsername,
      otherAvatarColor: otherAvatarColor,
      otherAvatarUrl: otherAvatarUrl,
      lastMessage: chatData['lastMessage'] ?? '',
      lastMessageTime: lastMessageTime,
    );
  }

  @override
  String toString() => 'RecentChat(with: $otherUsername)';
}

/// Active challenge (pending or accepted bet)
class ActiveChallenge {
  final String betId;
  final String opponentUserId;
  final String opponentUsername;
  final String opponentAvatarColor;
  final int coinAmount;
  final String status; // 'pending' or 'accepted'
  final bool isChallenger; // true if current user sent the bet
  final DateTime createdAt;

  ActiveChallenge({
    required this.betId,
    required this.opponentUserId,
    required this.opponentUsername,
    required this.opponentAvatarColor,
    required this.coinAmount,
    required this.status,
    required this.isChallenger,
    required this.createdAt,
  });

  /// Get status badge text
  String get statusBadgeText => status == 'pending' ? 'WAITING' : 'RACING';

  /// Get status badge color (use in UI)
  bool get isWaitingStatus => status == 'pending';

  /// Create from Appwrite document
  factory ActiveChallenge.fromAppwrite(
    Map<String, dynamic> betData,
    bool isChallenger,
    String opponentUsername,
    String opponentAvatarColor,
    String opponentUserId,
  ) {
    return ActiveChallenge(
      betId: betData['\$id'] ?? '',
      opponentUserId: opponentUserId,
      opponentUsername: opponentUsername,
      opponentAvatarColor: opponentAvatarColor,
      coinAmount: betData['coinAmount'] ?? 0,
      status: betData['status'] ?? 'pending',
      isChallenger: isChallenger,
      createdAt: DateTime.parse(
          betData['\$createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }

  @override
  String toString() =>
      'ActiveChallenge(vs: $opponentUsername, status: $status)';
}

/// Combined home data: all sections
class HomeData {
  final UserProfile profile;
  final List<ActiveChallenge> activeChallenges;
  final List<RaceResult> recentResults;
  final List<LeaderboardEntry> leaderboard;
  final List<RecentChat> recentChats;

  HomeData({
    required this.profile,
    required this.activeChallenges,
    required this.recentResults,
    required this.leaderboard,
    required this.recentChats,
  });

  @override
  String toString() =>
      'HomeData(profile: ${profile.username}, challenges: ${activeChallenges.length}, results: ${recentResults.length})';
}
