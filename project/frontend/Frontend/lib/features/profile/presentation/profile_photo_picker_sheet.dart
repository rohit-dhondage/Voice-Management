import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_tokens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/widgets.dart';
import '../../registration/data/dio_registration_repository.dart';
import '../../users/data/user_repository.dart';
import '../../users/domain/user_models.dart';
import 'profile_controller.dart';

/// Infers MIME type strictly within the allowed upload types (`image/jpeg`,
/// `image/png`, `image/webp`) from a picked file's name/extension.
/// Returns `null` for unsupported extensions.
String? inferProfilePhotoMimeType(String filename) {
  final lower = filename.trim().toLowerCase();
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  return null;
}

/// Opens a bottom sheet letting the user pick a profile photo from the gallery
/// or camera, validates JPEG/PNG/WebP <= 5 MB using the existing
/// `validateProfilePhotoUpload` helper, and uploads via
/// `POST /users/me/profile-photo`.
Future<void> showProfilePhotoPickerSheet({
  required BuildContext context,
  required WidgetRef ref,
  ImagePicker? picker,
}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    useSafeArea: true,
    builder: (sheetCtx) => Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Update Profile Photo', style: sheetCtx.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Supported formats: JPEG, PNG, or WebP (max 5 MB).',
            style: sheetCtx.textTheme.bodySmall?.copyWith(
              color: sheetCtx.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppPrimaryButton(
            label: 'Choose from Gallery',
            icon: Icons.photo_library_outlined,
            onPressed: () => Navigator.of(sheetCtx).pop(ImageSource.gallery),
          ),
          const SizedBox(height: AppSpacing.xs),
          AppSecondaryButton(
            label: 'Take a Photo',
            icon: Icons.camera_alt_outlined,
            onPressed: () => Navigator.of(sheetCtx).pop(ImageSource.camera),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: () => Navigator.of(sheetCtx).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return;

  final imagePicker = picker ?? ImagePicker();
  XFile? picked;
  try {
    picked = await imagePicker.pickImage(source: source);
  } catch (err) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open image picker: $err')),
    );
    return;
  }
  if (picked == null || !context.mounted) return;

  final mimeType = picked.mimeType?.toLowerCase().trim().isNotEmpty == true
      ? picked.mimeType!.toLowerCase().trim()
      : inferProfilePhotoMimeType(picked.name);
  if (mimeType == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Only JPEG, PNG, and WebP images are supported.'),
      ),
    );
    return;
  }

  final bytes = await picked.readAsBytes();
  final validationFailure = validateProfilePhotoUpload(
    bytes: bytes,
    contentType: mimeType,
  );
  if (validationFailure != null) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(validationFailure.message)),
    );
    return;
  }

  final res = await ref.read(userRepositoryProvider).uploadProfilePhoto(
        bytes: bytes,
        filename: picked.name,
        contentType: mimeType,
      );
  if (!context.mounted) return;
  switch (res) {
    case UserSuccess():
      await ref.read(profileControllerProvider.notifier).refresh();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile photo updated.')),
      );
    case UserError(:final failure):
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(failure.message)),
      );
  }
}
