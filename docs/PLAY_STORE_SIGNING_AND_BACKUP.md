# Play Store Release Signing & Backup Guide

## Current Verified Project Details
- **Package Name:** `com.battlearenadraw.game`
- **Version Code:** `4`
- **Version Name:** `0.5.0`
- **Target API:** `36` (Android 16), **Min SDK:** `24` (Android 7.0)
- **Existing Debug Keystore:** `%APPDATA%\Godot\keystores\debug.keystore` *(for local testing APKs only — cannot be uploaded to Google Play!)*
- **Existing Working APK:** `build\BattleArenaDraw.apk` (`37.16 MB` — kept untouched)
- **Release Export Preset:** `"Android AAB"` in `export_presets.cfg` (`gradle_build/use_gradle_build=true`, `gradle_build/export_format=1`, zero hardcoded passwords)
- **Git Safety:** `.gitignore` blocks `build/`, `android/build/`, `android/.build_version`, `*.apk`, `*.aab`, `*.jks`, `*.keystore`, `*.jks.bak`.

## Step 1: Run the Secure Keystore & AAB Builder (In Your Own Terminal)
Open **PowerShell** directly on your PC and run:

```powershell
cd e:\rakesh\game
powershell -ExecutionPolicy Bypass -File tools\setup_release_keystore_and_aab.ps1
```

What this script does safely:
1. Prompts you for a strong password (**hidden input**, confirmed twice, never printed or saved to disk).
2. Generates a **PKCS12 RSA-4096** upload keystore valid for **10,000 days** at:
   `C:\Users\user\.android-keystores\battle_arena_draw_upload.jks`
   *(Refuses to overwrite if one already exists!)*
3. Copies a **backup** to:
   `C:\Users\user\Documents\BattleArenaDraw_KeystoreBackup\battle_arena_draw_upload.jks`
   and saves the SHA-256 fingerprint (no password) to `backup_info.txt`.
4. Extracts Godot 4.8's installed `android_source.zip` into `android\build\` (gitignored).
5. Exports & signs **`build\BattleArenaDraw.aab`** using temporary in-memory environment variables (`GODOT_ANDROID_KEYSTORE_RELEASE_*`), then immediately clears them from memory.
6. Verifies the AAB signature (`jarsigner -verify`, printing certificate details via `keytool -printcert -jarfile` — self-signed warnings under `-strict` are normal for Google Play upload keys) and internal Play Bundle structure (`BundleConfig.pb`, `AndroidManifest.xml`, `dex/`, `lib/arm64-v8a/`, `META-INF/`).

## Step 2: Re-building Future AAB Releases
For future updates (`v0.6.0`, etc.), simply bump `version/code` and `version/name` in `export_presets.cfg` (both presets) and `update_checker.gd`, then re-run:
```powershell
powershell -ExecutionPolicy Bypass -File tools\setup_release_keystore_and_aab.ps1
```
It will automatically reuse your existing keystore (never overwrite it).

## Step 3: Critical Backup Checklist
If you lose your upload keystore and password, Google Play requires a formal upload-key reset request. Back up **both** right after running the script:
1. **Store the password** in a trusted password manager (Bitwarden, 1Password, Google Password Manager).
2. **Copy `battle_arena_draw_upload.jks`** to at least **two** separate places:
   - An offline USB drive stored safely.
   - An encrypted cloud vault (e.g., encrypted zip in private Drive).
3. **Never** email the `.jks` file in plain text or commit it to GitHub.
4. Enable **Google Play App Signing** when uploading your first AAB (Google manages the final distribution key while your `.jks` acts as the safely resettable upload key).
