import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart';
import 'appwrite_service.dart';

class AuthService {
  final Account _account = AppwriteService.instance.account;
  final Databases _db = AppwriteService.instance.databases;

  // ── Register ──
  Future<User> register({
    required String email,
    required String password,
    required String username,
    required String avatarColor,
  }) async {
    // 1. Create Appwrite auth account
    final user = await _account.create(
      userId: ID.unique(),
      email: email,
      password: password,
      name: username,
    );

    // 2. Create user profile document in DB
    await _db.createDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: user.$id,
      data: {
        'userId': user.$id,
        'username': username,
        'email': email,
        'avatarColor': avatarColor,
        'coins': 500, // Starting coins
        'wins': 0,
        'losses': 0,
      },
    );

    // 3. Auto login after register
    await _account.createEmailPasswordSession(
      email: email,
      password: password,
    );

    return user;
  }

  // ── Login ──
  Future<Session> login({
    required String email,
    required String password,
  }) async {
    return await _account.createEmailPasswordSession(
      email: email,
      password: password,
    );
  }

  // ── Logout ──
  Future<void> logout() async {
    await _account.deleteSession(sessionId: 'current');
  }

  // ── Get current logged in user ──
  Future<User?> getCurrentUser() async {
    try {
      return await _account.get();
    } catch (e) {
      return null;
    }
  }

  // ── Forgot password ──
  Future<void> sendPasswordReset({required String email}) async {
    await _account.createRecovery(
      email: email,
      url: 'https://hyper-racing.app/reset-password',
    );
  }

  // ── Check if session exists ──
  Future<bool> isLoggedIn() async {
    final user = await getCurrentUser();
    return user != null;
  }
}
