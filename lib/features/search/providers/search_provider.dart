import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:appwrite/models.dart' as appwrite_models;

import '../../../core/services/search_service.dart';
import '../../auth/providers/auth_provider.dart';

final searchServiceProvider = Provider<SearchService>((ref) {
  return SearchService();
});

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider =
    FutureProvider<List<appwrite_models.Document>>((ref) async {
  final query = ref.watch(searchQueryProvider).trim();
  if (query.isEmpty) {
    return [];
  }

  final authState = ref.read(authProvider);
  final currentUser = authState.value;
  if (currentUser == null) {
    throw Exception('No authenticated user found.');
  }

  return await ref.read(searchServiceProvider).searchUsers(
        query,
        excludeUserId: currentUser.$id,
      );
});
