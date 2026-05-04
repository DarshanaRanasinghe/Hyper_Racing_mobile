import 'dart:io';

import 'package:appwrite/appwrite.dart';
import 'package:appwrite/models.dart' as appwrite_models;
import 'package:flutter/material.dart';

import 'appwrite_service.dart';

class Profile {
  final String id;
  final String userId;
  final String username;
  final String email;
  final Color avatarColor;
  final String? avatarUrl;
  final int coins;
  final int wins;
  final int losses;
  final String bio;

  const Profile({
    required this.id,
    required this.userId,
    required this.username,
    required this.email,
    required this.avatarColor,
    required this.avatarUrl,
    required this.coins,
    required this.wins,
    required this.losses,
    required this.bio,
  });

  double get winRate {
    final total = wins + losses;
    if (total == 0) return 0;
    return (wins / total) * 100;
  }

  factory Profile.fromDocument(appwrite_models.Document document) {
    final data = document.data as Map<String, dynamic>;
    final rawColor = data['avatarColor']?.toString() ?? 'FF000000';
    final colorValue = int.tryParse(rawColor, radix: 16) ?? 0xFF000000;

    return Profile(
      id: document.$id,
      userId: data['userId']?.toString() ?? document.$id,
      username: data['username']?.toString() ?? '',
      email: data['email']?.toString() ?? '',
      avatarColor: Color(colorValue),
      avatarUrl: data['avatarUrl']?.toString(),
      coins: _safeInt(data['coins']),
      wins: _safeInt(data['wins']),
      losses: _safeInt(data['losses']),
      bio: data['bio']?.toString() ?? '',
    );
  }

  static int _safeInt(dynamic value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}

class ProfileStats {
  final int coins;
  final int wins;
  final int losses;

  const ProfileStats({
    required this.coins,
    required this.wins,
    required this.losses,
  });

  double get winRate {
    final total = wins + losses;
    if (total == 0) return 0;
    return (wins / total) * 100;
  }
}

class ProfileService {
  final Databases _db = AppwriteService.instance.databases;
  final Storage _storage = AppwriteService.instance.storage;

  Future<Profile> getUserProfile(String userId) async {
    final document = await _db.getDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: userId,
    );
    return Profile.fromDocument(document);
  }

  Future<Profile> updateProfile({
    required String userId,
    String? username,
    String? bio,
    String? avatarColor,
  }) async {
    final updateData = <String, dynamic>{};

    if (username != null) {
      updateData['username'] = username;
    }
    if (bio != null) {
      updateData['bio'] = bio;
    }
    if (avatarColor != null) {
      updateData['avatarColor'] = avatarColor;
    }

    if (updateData.isEmpty) {
      return getUserProfile(userId);
    }

    await _db.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: userId,
      data: updateData,
    );

    return getUserProfile(userId);
  }

  Future<String> uploadAvatar(String userId, File imageFile) async {
    final bytes = await imageFile.readAsBytes();

    // Delete old avatar if exists — ignore error if none
    try {
      await AppwriteService.instance.storage.deleteFile(
        bucketId: AppwriteService.storageBucket,
        fileId: 'avatar_$userId',
      );
    } catch (_) {}

    // Upload new avatar with predictable fileId so re-uploads replace old file
    final result = await AppwriteService.instance.storage.createFile(
      bucketId: AppwriteService.storageBucket,
      fileId: 'avatar_$userId',
      file: InputFile.fromBytes(
        bytes: bytes,
        filename: 'avatar_$userId.jpg',
      ),
    );

    // Build the public view URL
    final url =
        '${AppwriteService.endpoint}/storage/buckets/${AppwriteService.storageBucket}/files/${result.$id}/view?project=${AppwriteService.projectId}';

    // Save the URL back to the user document in DB
    await AppwriteService.instance.databases.updateDocument(
      databaseId: AppwriteService.databaseId,
      collectionId: AppwriteService.usersCollection,
      documentId: userId,
      data: {'avatarUrl': url},
    );

    return url;
  }

  Future<ProfileStats> getUserStats(String userId) async {
    final profile = await getUserProfile(userId);
    return ProfileStats(
      coins: profile.coins,
      wins: profile.wins,
      losses: profile.losses,
    );
  }
}
