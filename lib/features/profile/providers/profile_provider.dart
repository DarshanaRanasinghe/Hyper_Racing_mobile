import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/profile_service.dart';
import '../../../features/auth/providers/auth_provider.dart';

final profileServiceProvider = Provider<ProfileService>((ref) {
  return ProfileService();
});

final profileProvider = FutureProvider<Profile>((ref) async {
  final currentUser = await ref.watch(currentUserProvider.future);
  if (currentUser == null) {
    throw Exception('No authenticated user found.');
  }
  return await ref.read(profileServiceProvider).getUserProfile(currentUser.$id);
});

class ProfileNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;

  ProfileNotifier(this._ref) : super(const AsyncValue.data(null));

  Future<void> updateProfile({
    required String userId,
    String? username,
    String? bio,
    String? avatarColor,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(profileServiceProvider).updateProfile(
            userId: userId,
            username: username,
            bio: bio,
            avatarColor: avatarColor,
          );
      state = const AsyncValue.data(null);
      _ref.invalidate(profileProvider);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }

  Future<String> uploadAvatar({
    required String userId,
    required File imageFile,
  }) async {
    state = const AsyncValue.loading();
    try {
      final avatarUrl = await _ref.read(profileServiceProvider).uploadAvatar(
            userId,
            imageFile,
          );
      state = const AsyncValue.data(null);
      _ref.invalidate(profileProvider);
      return avatarUrl;
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
      rethrow;
    }
  }
}

final profileNotifier =
    StateNotifierProvider<ProfileNotifier, AsyncValue<void>>((ref) {
  return ProfileNotifier(ref);
});
