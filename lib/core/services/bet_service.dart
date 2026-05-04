// ═══════════════════════════════════════════════════
// UNITY GAME INTEGRATION — HOW TO SEND RACE RESULT
// ═══════════════════════════════════════════════════
// After the race ends in Unity, call the Appwrite REST API:
//
// PATCH https://cloud.appwrite.io/v1/databases/hyper_racing_db/collections/bets/documents/{betId}
//
// Headers:
//   Content-Type: application/json
//   X-Appwrite-Project: YOUR_PROJECT_ID
//   X-Appwrite-Key: YOUR_API_KEY  (server API key from Appwrite Console)
//
// Body:
// {
//   "data": {
//     "status": "completed",
//     "winnerId": "the_winner_userId"
//   }
// }
//
// The Flutter app listens via Realtime and automatically
// shows the result screen and transfers coins when it
// receives this update.
// ═══════════════════════════════════════════════════

import 'dart:convert';
import 'dart:math';

import 'package:appwrite/appwrite.dart';

import 'appwrite_service.dart';

class BetService {
  final Databases _db = AppwriteService.instance.databases;
  final Realtime _realtime = AppwriteService.instance.realtime;

  Future<String> createBet({
    required String challengerId,
    required String opponentId,
    required int coinAmount,
    required String chatId,
  }) async {
    final createdBet = await _db.createDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      documentId: ID.unique(),
      data: {
        'challengerId': challengerId,
        'opponentId': opponentId,
        'coinAmount': coinAmount,
        'status': 'pending',
        'winnerId': null,
        'chatId': chatId,
      },
    );

    final betId = createdBet.$id;
    final betPayload = jsonEncode(
      {
        'betId': betId,
        'coinAmount': coinAmount,
        'challengerId': challengerId,
      },
    );

    await _db.createDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.messagesCollection,
      documentId: ID.unique(),
      data: {
        'chatId': chatId,
        'senderId': challengerId,
        'content': betPayload,
        'type': 'bet',
      },
    );

    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.chatsCollection,
      documentId: chatId,
      data: {
        'lastMessage': 'Bet challenge sent',
        'lastMessageTime': DateTime.now().toUtc().toIso8601String(),
      },
    );

    return betId;
  }

  Future<void> respondToBet({
    required String betId,
    required bool accepted,
    required String responderId,
  }) async {
    final status = accepted ? 'accepted' : 'rejected';
    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      documentId: betId,
      data: {
        'status': status,
      },
    );
  }

  Future<String> acceptBetAndWait({
    required String betId,
    required String userId,
  }) async {
    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      documentId: betId,
      data: {
        'status': 'accepted',
      },
    );

    return betId;
  }

  Future<void> setGameResult({
    required String betId,
    required String winnerId,
    required String loserId,
    required int coinAmount,
  }) async {
    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      documentId: betId,
      data: {
        'status': 'completed',
        'winnerId': winnerId,
      },
    );

    await completeBet(
      betId: betId,
      winnerId: winnerId,
      loserId: loserId,
      coinAmount: coinAmount,
    );
  }

  Future<void> completeBet({
    required String betId,
    required String winnerId,
    required String loserId,
    required int coinAmount,
  }) async {
    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      documentId: betId,
      data: {
        'status': 'completed',
        'winnerId': winnerId,
      },
    );

    final winnerDocument = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: winnerId,
    );

    final loserDocument = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: loserId,
    );

    final winnerData = winnerDocument.data as Map<String, dynamic>;
    final loserData = loserDocument.data as Map<String, dynamic>;

    final winnerCoins = _safeInt(winnerData['coins']);
    final loserCoins = _safeInt(loserData['coins']);
    final winnerWins = _safeInt(winnerData['wins']);
    final loserLosses = _safeInt(loserData['losses']);

    final updatedWinnerCoins = winnerCoins + coinAmount;
    final updatedLoserCoins = max(loserCoins - coinAmount, 0);

    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: winnerId,
      data: {
        'coins': updatedWinnerCoins,
        'wins': winnerWins + 1,
      },
    );

    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: loserId,
      data: {
        'coins': updatedLoserCoins,
        'losses': loserLosses + 1,
      },
    );
  }

  Future<Map<String, dynamic>> getBet(String betId) async {
    final document = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      documentId: betId,
    );

    final data = document.data as Map<String, dynamic>;
    return {
      'id': document.$id,
      ...data,
    };
  }

  Future<Map<String, dynamic>> getBetWithPlayers(String betId) async {
    final betDocument = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.betsCollection,
      documentId: betId,
    );

    final betData = betDocument.data as Map<String, dynamic>;
    final challengerId = betData['challengerId']?.toString() ?? '';
    final opponentId = betData['opponentId']?.toString() ?? '';

    final challengerDocument = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: challengerId,
    );

    final opponentDocument = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: opponentId,
    );

    final challengerData = challengerDocument.data as Map<String, dynamic>;
    final opponentData = opponentDocument.data as Map<String, dynamic>;

    return {
      'id': betDocument.$id,
      ...betData,
      'challengerUsername': challengerData['username']?.toString() ?? '',
      'opponentUsername': opponentData['username']?.toString() ?? '',
      'coinAmount': _safeInt(betData['coinAmount']),
      'status': betData['status']?.toString() ?? '',
      'winnerId': betData['winnerId']?.toString(),
    };
  }

  RealtimeSubscription subscribeToBetStatus(
    String betId,
    void Function(String status, String? winnerId) onUpdate,
  ) {
    final subscription = _realtime.subscribe([
      'databases.${AppwriteService.databaseId}.collections.${AppwriteService.betsCollection}.documents',
    ]);

    subscription.stream.listen((event) {
      final payload = event.payload as Map<String, dynamic>?;
      if (payload == null) return;

      final payloadId = payload[r'$id']?.toString();
      if (payloadId != betId) return;

      final status = payload['status']?.toString() ?? '';
      final winnerId = payload['winnerId']?.toString();
      onUpdate(status, winnerId);
    });

    return subscription;
  }

  Future<int> getUserCoins(String userId) async {
    final userDocument = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: userId,
    );

    final data = userDocument.data as Map<String, dynamic>;
    return _safeInt(data['coins']);
  }

  int _safeInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}
