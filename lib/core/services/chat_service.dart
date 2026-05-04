import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;

import 'appwrite_service.dart';

class Chat {
  final String id;
  final String chatId;
  final String otherUserId;
  final String otherUsername;
  final String? otherAvatarUrl;
  final String otherAvatarColor;
  final String lastMessage;
  final DateTime lastMessageTime;

  Chat({
    required this.id,
    required this.chatId,
    required this.otherUserId,
    required this.otherUsername,
    required this.otherAvatarUrl,
    required this.otherAvatarColor,
    required this.lastMessage,
    required this.lastMessageTime,
  });

  factory Chat.fromDocument(
    appwrite_models.Document document,
    appwrite_models.Document otherUserDocument,
  ) {
    final data = document.data as Map<String, dynamic>;
    final lastMessage = data['lastMessage']?.toString() ?? '';
    final lastMessageTimeRaw = data['lastMessageTime']?.toString();
    final lastMessageTime = lastMessageTimeRaw != null
        ? DateTime.tryParse(lastMessageTimeRaw) ?? DateTime.now()
        : DateTime.now();

    final otherData = otherUserDocument.data as Map<String, dynamic>;
    return Chat(
      id: document.$id,
      chatId: document.$id,
      otherUserId: otherUserDocument.$id,
      otherUsername: otherData['username']?.toString() ?? 'Racer',
      otherAvatarUrl: otherData['avatarUrl']?.toString(),
      otherAvatarColor: otherData['avatarColor']?.toString() ?? 'FF0000',
      lastMessage: lastMessage,
      lastMessageTime: lastMessageTime,
    );
  }
}

class ChatMessage {
  final String id;
  final String chatId;
  final String senderId;
  final String content;
  final String type;
  final DateTime createdAt;

  ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    final createdAtRaw =
        map['\$createdAt']?.toString() ?? map['createdAt']?.toString();
    return ChatMessage(
      id: map[r'$id']?.toString() ?? '',
      chatId: map['chatId']?.toString() ?? '',
      senderId: map['senderId']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      type: map['type']?.toString() ?? 'text',
      createdAt: createdAtRaw != null
          ? DateTime.tryParse(createdAtRaw) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class ChatService {
  final Databases _db = AppwriteService.instance.databases;
  final Realtime _realtime = AppwriteService.instance.realtime;

  Future<String> getOrCreateChat(
    String currentUserId,
    String otherUserId,
  ) async {
    if (currentUserId == otherUserId) {
      throw Exception('Cannot start a chat with yourself.');
    }

    final existing = await _db.listDocuments(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.chatsCollection,
      queries: [
        Query.contains('participants', currentUserId),
      ],
    );

    for (final document in existing.documents) {
      final data = document.data as Map<String, dynamic>;
      final participants =
          List<String>.from(data['participants'] ?? <String>[]);
      if (participants.length == 2 &&
          participants.contains(currentUserId) &&
          participants.contains(otherUserId)) {
        return document.$id;
      }
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final createdChat = await _db.createDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.chatsCollection,
      documentId: ID.unique(),
      data: {
        'participants': [currentUserId, otherUserId],
        'lastMessage': '',
        'lastMessageTime': now,
      },
    );

    return createdChat.$id;
  }

  Future<List<Chat>> getUserChats(String userId) async {
    final result = await _db.listDocuments(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.chatsCollection,
      queries: [
        Query.contains('participants', userId),
        Query.orderDesc('lastMessageTime'),
      ],
    );

    final chats = <Chat>[];
    for (final document in result.documents) {
      final data = document.data as Map<String, dynamic>;
      final participants =
          List<String>.from(data['participants'] ?? <String>[]);
      final otherUserId = participants.firstWhere(
        (id) => id != userId,
        orElse: () => userId,
      );

      final otherUserDoc = await _db.getDocument(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        documentId: otherUserId,
      );

      chats.add(Chat.fromDocument(document, otherUserDoc));
    }

    return chats;
  }

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String content,
  }) async {
    await _db.createDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.messagesCollection,
      documentId: ID.unique(),
      data: {
        'chatId': chatId,
        'senderId': senderId,
        'content': content,
        'type': 'text',
      },
    );

    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.chatsCollection,
      documentId: chatId,
      data: {
        'lastMessage': content,
        'lastMessageTime': DateTime.now().toUtc().toIso8601String(),
      },
    );
  }

  Future<List<ChatMessage>> getChatMessages(String chatId) async {
    final result = await _db.listDocuments(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.messagesCollection,
      queries: [
        Query.equal('chatId', chatId),
        Query.orderAsc('\$createdAt'),
      ],
    );

    return result.documents
        .map((document) =>
            ChatMessage.fromMap(document.data as Map<String, dynamic>))
        .toList();
  }

  RealtimeSubscription subscribeToChatMessages(
    String chatId,
    void Function(ChatMessage message) onNewMessage,
  ) {
    final subscription = _realtime.subscribe([
      'databases.${AppwriteService.databaseId}.collections.${AppwriteService.messagesCollection}.documents',
    ]);

    subscription.stream.listen((event) {
      final payload = event.payload as Map<String, dynamic>?;
      if (payload == null) return;
      if (payload['chatId']?.toString() != chatId) return;
      final message = ChatMessage.fromMap(payload);
      onNewMessage(message);
    });

    return subscription;
  }
}
