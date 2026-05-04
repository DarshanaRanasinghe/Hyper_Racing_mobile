import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/gradient_button.dart';
import '../providers/profile_provider.dart';
import '../../../core/services/profile_service.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final List<Color> _avatarColors = [
    AppColors.primary,
    AppColors.info,
    AppColors.accent,
    AppColors.success,
    const Color(0xFF9C27B0),
    const Color(0xFFFF6F00),
  ];
  int _selectedColorIndex = 0;
  File? _avatarFile;
  bool _initialized = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _initialize(Profile profile) {
    if (_initialized) return;
    _initialized = true;
    _usernameController.text = profile.username;
    _bioController.text = profile.bio;
    final index = _avatarColors.indexWhere(
      (color) => color.value == profile.avatarColor.value,
    );
    _selectedColorIndex = index >= 0 ? index : 0;
  }

  Future<void> _pickAvatar() async {
    final result = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (result == null) return;
    setState(() => _avatarFile = File(result.path));
  }

  Future<void> _saveProfile(Profile profile) async {
    if (!_formKey.currentState!.validate()) return;
    final notifier = ref.read(profileNotifier.notifier);
    final isLoading = ref.read(profileNotifier).isLoading;
    if (isLoading) return;

    try {
      if (_avatarFile != null) {
        await notifier.uploadAvatar(
          userId: profile.userId,
          imageFile: _avatarFile!,
        );
      }

      await notifier.updateProfile(
        userId: profile.userId,
        username: _usernameController.text.trim(),
        bio: _bioController.text.trim(),
        avatarColor: _avatarColors[_selectedColorIndex]
            .value
            .toRadixString(16)
            .padLeft(8, '0'),
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString(),
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final actionState = ref.watch(profileNotifier);
    final isSaving = actionState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      appBar: AppBar(
        backgroundColor: AppColors.bgDark,
        elevation: 0,
        title: const Text('EDIT PROFILE'),
        centerTitle: true,
      ),
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w),
            child: Text(
              'Unable to load profile. ${error.toString()}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
        data: (profile) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _initialize(profile);
          });

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
              physics: const BouncingScrollPhysics(),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      onTap: _pickAvatar,
                      child: Center(
                        child: Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 110.w,
                              height: 110.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.bgElevated,
                                border: Border.all(
                                  color: AppColors.accent,
                                  width: 2,
                                ),
                              ),
                              child: ClipOval(
                                child: _avatarFile != null
                                    ? Image.file(
                                        _avatarFile!,
                                        fit: BoxFit.cover,
                                      )
                                    : profile.avatarUrl != null &&
                                            profile.avatarUrl!.isNotEmpty
                                        ? CachedNetworkImage(
                                            imageUrl: profile.avatarUrl!,
                                            fit: BoxFit.cover,
                                            placeholder: (context, url) =>
                                                const Center(
                                              child: CircularProgressIndicator(
                                                color: AppColors.primary,
                                              ),
                                            ),
                                            errorWidget:
                                                (context, url, error) =>
                                                    Container(
                                              color: profile.avatarColor
                                                  .withOpacity(0.25),
                                              child: Center(
                                                child: Text(
                                                  profile.username.isEmpty
                                                      ? 'H'
                                                      : profile.username
                                                          .substring(0, 1)
                                                          .toUpperCase(),
                                                  style: TextStyle(
                                                    fontFamily: 'Orbitron',
                                                    fontSize: 36.sp,
                                                    fontWeight: FontWeight.w700,
                                                    color: profile.avatarColor,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          )
                                        : Container(
                                            color: profile.avatarColor
                                                .withOpacity(0.25),
                                            child: Center(
                                              child: Text(
                                                profile.username.isEmpty
                                                    ? 'H'
                                                    : profile.username
                                                        .substring(0, 1)
                                                        .toUpperCase(),
                                                style: TextStyle(
                                                  fontFamily: 'Orbitron',
                                                  fontSize: 36.sp,
                                                  fontWeight: FontWeight.w700,
                                                  color: profile.avatarColor,
                                                ),
                                              ),
                                            ),
                                          ),
                              ),
                            ),
                            Container(
                              width: 34.w,
                              height: 34.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.primary,
                                border: Border.all(
                                  color: AppColors.bgDark,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_outlined,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 24.h),
                    Text(
                      'Avatar color',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textMuted,
                        letterSpacing: 1.5,
                      ),
                    ),
                    SizedBox(height: 12.h),
                    Wrap(
                      spacing: 12.w,
                      runSpacing: 12.h,
                      children: List.generate(
                        _avatarColors.length,
                        (index) {
                          final color = _avatarColors[index];
                          return GestureDetector(
                            onTap: () {
                              setState(() => _selectedColorIndex = index);
                            },
                            child: Container(
                              width: 44.w,
                              height: 44.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: color,
                                border: Border.all(
                                  color: _selectedColorIndex == index
                                      ? AppColors.accent
                                      : AppColors.bgDark,
                                  width: 2,
                                ),
                              ),
                              child: _selectedColorIndex == index
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 24.h),
                    Text(
                      'USERNAME',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textMuted,
                        letterSpacing: 1.5,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    TextFormField(
                      controller: _usernameController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'your gamer tag',
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: AppColors.textMuted,
                        ),
                        filled: true,
                        fillColor: AppColors.bgSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter a username';
                        }
                        if (value.trim().length < 3) {
                          return 'Username must be at least 3 characters';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 20.h),
                    Text(
                      'BIO',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColors.textMuted,
                        letterSpacing: 1.5,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    TextFormField(
                      controller: _bioController,
                      maxLength: 200,
                      maxLines: 5,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Let your rivals know who you are',
                        counterStyle:
                            const TextStyle(color: AppColors.textSecondary),
                        filled: true,
                        fillColor: AppColors.bgSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (value) {
                        if (value != null && value.length > 200) {
                          return 'Bio can be at most 200 characters';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: 28.h),
                    GradientButton(
                      label: isSaving ? 'SAVING...' : 'SAVE PROFILE',
                      isLoading: isSaving,
                      onPressed: () => _saveProfile(profile),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
