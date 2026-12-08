import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vagabond/core/constants/app_strings.dart';
import 'package:vagabond/core/widgets/custom_button.dart';
import 'package:vagabond/core/widgets/custom_snackbar.dart';
import 'package:vagabond/core/widgets/custom_text_form_field.dart';
import 'package:vagabond/core/widgets/glass_card.dart';
import 'package:vagabond/features/auth/domain/entities/user.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_event.dart';
import 'package:vagabond/features/auth/presentation/bloc/auth_state.dart';

class EditProfileScreen extends StatefulWidget {
  final ImagePicker? imagePicker;

  const EditProfileScreen({super.key, this.imagePicker});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fullNameController;
  late final TextEditingController _bioController;
  late final TextEditingController _locationController;
  late final TextEditingController _websiteController;
  late final TextEditingController _businessEmailController;
  late final ImagePicker _picker;

  bool _isPrivate = false;
  File? _selectedProfilePicture;
  File? _selectedCoverPhoto;

  static final RegExp _emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');

  @override
  void initState() {
    super.initState();
    _picker = widget.imagePicker ?? ImagePicker();
    final user = context.read<AuthBloc>().currentUser;
    _fullNameController = TextEditingController(text: user?.fullName ?? '');
    _bioController = TextEditingController(text: user?.bio ?? '');
    _locationController = TextEditingController(text: user?.location ?? '');
    _websiteController = TextEditingController(text: user?.website ?? '');
    _businessEmailController = TextEditingController(text: user?.businessEmail ?? '');
    _isPrivate = user?.isPrivate ?? false;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _websiteController.dispose();
    _businessEmailController.dispose();
    super.dispose();
  }

  void _popScreen([bool updated = false]) {
    if (GoRouter.maybeOf(context) != null) {
      context.pop(updated);
    } else {
      Navigator.of(context).maybePop(updated);
    }
  }

  Future<void> _pickImage({required bool isCover, required ImageSource source}) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: isCover ? 1920 : 1080,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      setState(() {
        if (isCover) {
          _selectedCoverPhoto = File(picked.path);
        } else {
          _selectedProfilePicture = File(picked.path);
        }
      });
    } catch (e) {
      if (mounted) {
        CustomSnackBar.showError(context, e.toString().replaceAll('Exception: ', ''));
      }
    }
  }

  void _showImageSourceSheet({required bool isCover}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCover ? AppStrings.editProfileChangeCover : AppStrings.editProfileChangePhoto,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined, color: Color(0xFF818CF8)),
                  title: const Text(AppStrings.editProfileChooseFromGallery, style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickImage(isCover: isCover, source: ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFF818CF8)),
                  title: const Text(AppStrings.editProfileTakePhoto, style: TextStyle(color: Colors.white)),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _pickImage(isCover: isCover, source: ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String? _validateWebsite(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.contains(' ')) return AppStrings.editProfileWebsiteInvalid;
    final candidate = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(candidate);
    if (uri == null || uri.host.isEmpty || !uri.host.contains('.')) {
      return AppStrings.editProfileWebsiteInvalid;
    }
    return null;
  }

  void _submitProfile(User? user) {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final isBusiness = user?.accountType.toLowerCase() == 'business';
    context.read<AuthBloc>().add(
      UpdateProfileRequested(
        fullName: _fullNameController.text.trim(),
        bio: _bioController.text.trim(),
        location: _locationController.text.trim(),
        website: _websiteController.text.trim(),
        businessEmail: isBusiness ? _businessEmailController.text.trim() : null,
        isPrivate: _isPrivate,
        profilePicture: _selectedProfilePicture,
        coverPhoto: _selectedCoverPhoto,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUpdateProfileSuccess) {
          CustomSnackBar.showSuccess(context, state.message);
          _popScreen(true);
        } else if (state is AuthFailure) {
          CustomSnackBar.showError(context, state.error);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;
        final user = context.read<AuthBloc>().currentUser;
        final isBusiness = user?.accountType.toLowerCase() == 'business';

        return Scaffold(
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: isLoading ? null : () => _popScreen(false),
            ),
            title: const Text(
              AppStrings.editProfileTitle,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
          extendBodyBehindAppBar: true,
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF0F172A), // Slate 900
                  Color(0xFF1E1B4B), // Indigo 950
                  Color(0xFF0F172A), // Slate 900
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildMediaHeader(user: user, isLoading: isLoading),
                      const SizedBox(height: 58),
                      if (user != null) ...[
                        _buildAccountInfoBanner(user),
                        const SizedBox(height: 20),
                      ],
                      GlassCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            CustomTextFormField(
                              controller: _fullNameController,
                              labelText: AppStrings.editProfileFullNameLabel,
                              hintText: AppStrings.editProfileFullNameHint,
                              enabled: !isLoading,
                              textInputAction: TextInputAction.next,
                              prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF818CF8)),
                              validator: (value) {
                                final trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return AppStrings.editProfileFullNameRequired;
                                }
                                if (trimmed.length > 60) {
                                  return 'Full name must be 60 characters or less';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),
                            CustomTextFormField(
                              controller: _bioController,
                              labelText: AppStrings.editProfileBioLabel,
                              hintText: AppStrings.editProfileBioHint,
                              enabled: !isLoading,
                              minLines: 2,
                              maxLines: 4,
                              keyboardType: TextInputType.multiline,
                              onChanged: (_) => setState(() {}),
                              prefixIcon: const Icon(Icons.notes_outlined, color: Color(0xFF818CF8)),
                              validator: (value) {
                                if ((value?.trim().length ?? 0) > 500) {
                                  return 'Bio must be 500 characters or less';
                                }
                                return null;
                              },
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 6, right: 4),
                              child: Text(
                                '${_bioController.text.trim().length}/500',
                                textAlign: TextAlign.end,
                                style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12),
                              ),
                            ),
                            const SizedBox(height: 12),
                            CustomTextFormField(
                              controller: _locationController,
                              labelText: AppStrings.editProfileLocationLabel,
                              hintText: AppStrings.editProfileLocationHint,
                              enabled: !isLoading,
                              textInputAction: TextInputAction.next,
                              prefixIcon: const Icon(Icons.location_on_outlined, color: Color(0xFF818CF8)),
                            ),
                            const SizedBox(height: 16),
                            CustomTextFormField(
                              controller: _websiteController,
                              labelText: AppStrings.editProfileWebsiteLabel,
                              hintText: AppStrings.editProfileWebsiteHint,
                              enabled: !isLoading,
                              keyboardType: TextInputType.url,
                              textInputAction: isBusiness ? TextInputAction.next : TextInputAction.done,
                              prefixIcon: const Icon(Icons.link, color: Color(0xFF818CF8)),
                              validator: _validateWebsite,
                            ),
                            if (isBusiness) ...[
                              const SizedBox(height: 16),
                              CustomTextFormField(
                                controller: _businessEmailController,
                                labelText: AppStrings.editProfileBusinessEmailLabel,
                                hintText: AppStrings.editProfileBusinessEmailHint,
                                enabled: !isLoading,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.done,
                                prefixIcon: const Icon(Icons.business_center_outlined, color: Color(0xFF818CF8)),
                                validator: (value) {
                                  final trimmed = value?.trim() ?? '';
                                  if (trimmed.isNotEmpty && !_emailRegex.hasMatch(trimmed)) {
                                    return AppStrings.editProfileBusinessEmailInvalid;
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        child: Row(
                          children: [
                            const Icon(Icons.lock_outline, color: Color(0xFF818CF8)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    AppStrings.editProfilePrivateAccount,
                                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    AppStrings.editProfilePrivateAccountSubtitle,
                                    style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: _isPrivate,
                              activeColor: const Color(0xFF6366F1),
                              onChanged: isLoading ? null : (value) => setState(() => _isPrivate = value),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      CustomButton(
                        text: AppStrings.editProfileSaveButton,
                        isLoading: isLoading,
                        onPressed: isLoading ? null : () => _submitProfile(user),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMediaHeader({required User? user, required bool isLoading}) {
    final coverProvider = _selectedCoverPhoto != null
        ? FileImage(_selectedCoverPhoto!) as ImageProvider
        : (user != null && user.coverPhotoUrl.isNotEmpty ? CachedNetworkImageProvider(user.coverPhotoUrl) : null);

    final avatarProvider = _selectedProfilePicture != null
        ? FileImage(_selectedProfilePicture!) as ImageProvider
        : (user != null && user.profilePictureUrl.isNotEmpty
            ? CachedNetworkImageProvider(user.profilePictureUrl)
            : null);

    final initial = (user != null && user.fullName.isNotEmpty) ? user.fullName[0].toUpperCase() : 'U';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        GestureDetector(
          onTap: isLoading ? null : () => _showImageSourceSheet(isCover: true),
          child: Container(
            height: 168,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
              gradient: const LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              image: coverProvider != null ? DecorationImage(image: coverProvider, fit: BoxFit.cover) : null,
            ),
            child: Stack(
              children: [
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F172A).withOpacity(0.75),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.15)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.camera_alt_outlined, color: Colors.white, size: 15),
                        SizedBox(width: 6),
                        Text(
                          AppStrings.editProfileChangeCover,
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 16,
          bottom: -44,
          child: GestureDetector(
            onTap: isLoading ? null : () => _showImageSourceSheet(isCover: false),
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF0F172A),
                    border: Border.all(color: const Color(0xFF6366F1), width: 2),
                  ),
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: const Color(0xFF1E1B4B),
                    backgroundImage: avatarProvider,
                    child: avatarProvider == null
                        ? Text(
                            initial,
                            style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                          )
                        : null,
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF0F172A), width: 2),
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 14),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountInfoBanner(User user) {
    return Row(
      children: [
        Text(
          '@${user.username}',
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFF6366F1).withOpacity(0.18),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.35)),
          ),
          child: Text(
            user.accountType.isEmpty ? 'PERSONAL' : user.accountType.toUpperCase(),
            style: const TextStyle(color: Color(0xFF818CF8), fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
