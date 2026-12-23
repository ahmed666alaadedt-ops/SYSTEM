# SYSTEM Android APK install/update contract

Date: 2026-12-23

## Which APK is which

- Primary integrated phone test: `SYSTEM-native-android-preview-apk`
  - Android application ID: `com.system.irtqaa.preview`
  - Contains the launcher/startup video and embeds the canonical Godot `main.pck`.
  - Preview build uses a local guest account and is not the production Firebase package.
- Standalone Godot export: `SYSTEM-WORLD-canonical-android-debug-apk`
  - Android application ID: `com.system.world`
  - Intended for isolated Godot export/runtime checks, not the normal integrated app-shell flow.

Do not install one artifact over the other; their application IDs are intentionally different.

## Stable debug signing

GitHub-hosted runners are temporary. Their automatically generated Android debug keys change between jobs, so a new APK can fail Android's update-signature check against an earlier APK with the same application ID.

The workflows now support one owner-managed debug keystore through these repository Actions secrets:

- `SYSTEM_ANDROID_DEBUG_KEYSTORE_BASE64`
- `SYSTEM_ANDROID_DEBUG_STORE_PASSWORD`
- `SYSTEM_ANDROID_DEBUG_KEY_ALIAS`
- `SYSTEM_ANDROID_DEBUG_KEY_PASSWORD`

Use a private debug keystore owned by the project owner. Never commit the keystore, passwords, or base64 key to this public repository. For the Godot export preset, the keystore password and key password must be identical; set the two password secrets to the same value.

When all four secrets are present, both workflows use the same signing identity. Until then, the workflows use temporary fallback keys and explicitly warn that their APKs are clean-install builds, not reliable update installs.

## Existing installations

An APK signed with a previous temporary CI key cannot be updated in place by a different key. Before removing an older installation, preserve any local-only save/profile data and confirm cloud/account sync. A one-time clean reinstall may be required for an old temporary-key build. Once the stable owner-managed key is configured, later builds can update the same package without changing its signing identity.

## Build verification

The workflows verify the package ID and run Android APK signature verification before uploading artifacts. CI success is not a substitute for installing and visually testing on the HONOR 50.
