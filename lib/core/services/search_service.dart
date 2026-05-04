import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;

import 'appwrite_service.dart';

class SearchService {
  final Databases _db = AppwriteService.instance.databases;

  Future<List<appwrite_models.Document>> searchUsers(
    String query, {
    String? excludeUserId,
  }) async {
    final queries = <String>[Query.search('username', query)];

    if (excludeUserId != null && excludeUserId.isNotEmpty) {
      queries.add(Query.notEqual('userId', excludeUserId));
    }
    queries.add(Query.orderAsc('username'));

    try {
      final result = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        queries: queries,
      );
      if (result.documents.isNotEmpty) {
        return result.documents;
      }

      // If the fulltext query returns no results, try exact username matching.
      final exactQueries = <String>[Query.equal('username', query)];
      if (excludeUserId != null && excludeUserId.isNotEmpty) {
        exactQueries.add(Query.notEqual('userId', excludeUserId));
      }
      exactQueries.add(Query.orderAsc('username'));

      final exactResult = await _db.listDocuments(
        databaseId: AppwriteService.databaseId,
        collectionId: AppwriteService.usersCollection,
        queries: exactQueries,
      );
      return exactResult.documents;
    } on AppwriteException catch (error) {
      if (error.code == 400 &&
          error.message?.contains('fulltext index') == true) {
        final fallbackQueries = <String>[Query.equal('username', query)];
        if (excludeUserId != null && excludeUserId.isNotEmpty) {
          fallbackQueries.add(Query.notEqual('userId', excludeUserId));
        }
        fallbackQueries.add(Query.orderAsc('username'));

        final fallbackResult = await _db.listDocuments(
          databaseId: AppwriteService.databaseId,
          collectionId: AppwriteService.usersCollection,
          queries: fallbackQueries,
        );
        return fallbackResult.documents;
      }
      rethrow;
    }
  }
}
