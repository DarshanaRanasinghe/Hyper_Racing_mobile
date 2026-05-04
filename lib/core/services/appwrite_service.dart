import 'package:appwrite/appwrite.dart';

import '../config/app_secrets.dart';

class AppwriteService {
  // Singleton
  AppwriteService._();
  static final AppwriteService instance = AppwriteService._();

  static String get projectId => AppSecrets.appwriteProjectId;
  static String get endpoint => AppSecrets.appwriteEndpoint;

  // Database & collection IDs (we create these in Step 6)
  static const String databaseId = 'hyper_racing_db';
  static const String usersCollection = 'users';
  static const String chatsCollection = 'chats';
  static const String messagesCollection = 'messages';
  static const String betsCollection = 'bets';
  static const String racesCollection = 'race_results';
  static const String skinsCollection = 'skins';

  // Storage bucket IDs
  static const String storageBucket = 'hyper_racing_storage';

  // ── SDK clients ──
  late final Client client;
  late final Account account;
  late final Databases databases;
  late final Storage storage;
  late final Realtime realtime;

  bool get isConfigured =>
      projectId.isNotEmpty && projectId != 'YOUR_PROJECT_ID';

  void init() {
    if (!isConfigured) {
      throw StateError(
        'Appwrite is not configured. Set AppwriteService.projectId to your Appwrite project ID.',
      );
    }

    client = Client()
      ..setEndpoint(endpoint)
      ..setProject(projectId)
      ..setSelfSigned(status: false);

    account = Account(client);
    databases = Databases(client);
    storage = Storage(client);
    realtime = Realtime(client);
  }
}
