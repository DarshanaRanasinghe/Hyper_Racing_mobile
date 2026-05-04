import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:appwrite/appwrite.dart' as appwrite;

import '../../../core/services/chat_service.dart';
import '../../auth/providers/auth_provider.dart';

final chatServiceProvider = Provider<ChatService>((ref) {
  return ChatService();
});

final userChatsProvider = FutureProvider<List<Chat>>((ref) async {
  final authState = ref.read(authProvider);
  final currentUser = authState.value;
  if (currentUser == null) {
    throw Exception('No authenticated user found.');
  }

  return await ref.read(chatServiceProvider).getUserChats(currentUser.$id);
});

final chatMessagesProvider =
    FutureProvider.family<List<ChatMessage>, String>((ref, chatId) async {
  return await ref.read(chatServiceProvider).getChatMessages(chatId);
});

final chatNotifierProvider = AutoDisposeStateNotifierProvider.family<
    ChatNotifier, AsyncValue<void>, String>((ref, chatId) {
  final notifier = ChatNotifier(ref, chatId);
  ref.onDispose(() {
    notifier.dispose();
  });
  return notifier;
});

class ChatNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  final String chatId;
  appwrite.RealtimeSubscription? _subscription;

  ChatNotifier(this._ref, this.chatId) : super(const AsyncValue.data(null)) {
    subscribe();
  }

  Future<void> sendMessage({
    required String senderId,
    required String content,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(chatServiceProvider).sendMessage(
            chatId: chatId,
            senderId: senderId,
            content: content,
          );
      state = const AsyncValue.data(null);
      _ref.invalidate(chatMessagesProvider(chatId));
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  void subscribe() {
    _subscription?.close();
    _subscription = _ref.read(chatServiceProvider).subscribeToChatMessages(
      chatId,
      (message) {
        _ref.invalidate(chatMessagesProvider(chatId));
      },
    );
  }

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }
}
