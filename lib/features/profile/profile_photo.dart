import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import '../../core/state/profile_photo_store.dart';
import '../../core/theme/app_theme.dart';
import '../../models/auth_session_model.dart';
import '../../widgets/glass.dart';

/// Lets the user pick a photo from the gallery; it is kept on this device.
Future<void> pickProfilePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 512,
    maxHeight: 512,
    imageQuality: 85,
  );
  if (file == null) return;
  await ProfilePhotoStore.set(await file.readAsBytes());
}

/// Choose a new photo, or remove the current one. Used by the profile page
/// and the menu.
void showProfilePhotoOptions(BuildContext context, bool hasPhoto) {
  final l10n = context.l10n;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            key: const Key('photo_choose'),
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l10n.profilePhotoChoose),
            onTap: () {
              Navigator.of(sheetContext).pop();
              pickProfilePhoto();
            },
          ),
          if (hasPhoto)
            ListTile(
              key: const Key('photo_remove'),
              leading: Icon(
                Icons.delete_outline_rounded,
                color: sheetContext.tokens.danger,
              ),
              title: Text(l10n.profilePhotoRemove),
              onTap: () {
                Navigator.of(sheetContext).pop();
                ProfilePhotoStore.remove();
              },
            ),
        ],
      ),
    ),
  );
}

/// Initials on pale lime, or the chosen photo, in a lime ring with a black
/// camera button at the bottom right. Tapping adds, changes or removes the
/// photo.
class GlassProfilePhoto extends StatelessWidget {
  final AuthUser user;
  final double size;

  /// Key of the tappable area (tests find the button by it).
  final Key tapKey;

  /// Width of the lime ring.
  final double ringWidth;

  const GlassProfilePhoto({
    super.key,
    required this.user,
    this.size = 76,
    this.tapKey = const Key('profile_photo'),
    this.ringWidth = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: ProfilePhotoStore.photo,
      builder: (context, photo, _) => Semantics(
        button: true,
        label: context.l10n.profilePhotoEdit,
        child: InkWell(
          key: tapKey,
          customBorder: const CircleBorder(),
          onTap: () => showProfilePhotoOptions(context, photo != null),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: GlassTone.limeWash,
                  border: Border.all(
                    color: AppTheme.lime.withValues(alpha: 0.85),
                    width: ringWidth,
                  ),
                  image: photo == null
                      ? null
                      : DecorationImage(
                          image: MemoryImage(photo),
                          fit: BoxFit.cover,
                        ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 14,
                      offset: Offset(0, 6),
                      spreadRadius: -4,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: photo == null
                    ? Text(
                        user.initials,
                        style: TextStyle(
                          fontSize: size * 0.34,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.limeDeep,
                        ),
                      )
                    : null,
              ),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: GlassTone.blackMetal,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.photo_camera_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
