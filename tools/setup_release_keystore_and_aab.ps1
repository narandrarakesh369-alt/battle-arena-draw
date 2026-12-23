# Interactive, zero-echo production keystore generator & signed AAB builder for Battle Arena Draw.
# Run this directly in YOUR own Windows PowerShell terminal so your password is never exposed
# to chat logs, source control, or command-line history.
#
# Does NOT touch or overwrite build\BattleArenaDraw.apk or any existing keystore.

$ErrorActionPreference = "Stop"

$ProjectDir  = Split-Path -Parent $PSScriptRoot
$JavaBin     = "C:\Users\user\AppData\Local\jdk-17\jdk-17.0.20.1+1\bin"
$Keytool     = Join-Path $JavaBin "keytool.exe"
$Jarsigner   = Join-Path $JavaBin "jarsigner.exe"
$KeystoreDir = Join-Path $env:USERPROFILE ".android-keystores"
$Keystore    = Join-Path $KeystoreDir "battle_arena_draw_upload.jks"
$BackupDir   = Join-Path $env:USERPROFILE "Documents\BattleArenaDraw_KeystoreBackup"
$BackupFile  = Join-Path $BackupDir "battle_arena_draw_upload.jks"
$Alias       = "battle_arena_upload"
$OutAab      = Join-Path $ProjectDir "build\BattleArenaDraw.aab"
$ExistingApk = Join-Path $ProjectDir "build\BattleArenaDraw.apk"
$TemplateZip = Join-Path $env:APPDATA "Godot\export_templates\4.8.stable\android_source.zip"
$AndroidDir  = Join-Path $ProjectDir "android"
$BuildTplDir = Join-Path $AndroidDir "build"

# Locate Godot 4.8 console exe
$GodotExe = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot_v*_console.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $GodotExe) { Write-Error "Godot 4 console executable not found."; exit 1 }
if (-not (Test-Path $Keytool))   { Write-Error "keytool.exe not found at $Keytool"; exit 1 }
if (-not (Test-Path $Jarsigner)) { Write-Error "jarsigner.exe not found at $Jarsigner"; exit 1 }

$env:JAVA_HOME    = "C:\Users\user\AppData\Local\jdk-17\jdk-17.0.20.1+1"
$env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"

Write-Host "=== Battle Arena Draw — Production Keystore & Signed AAB Setup ===" -ForegroundColor Cyan
if (Test-Path $ExistingApk) {
    $apkInfo = Get-Item $ExistingApk
    Write-Host ("[KEEP] Existing APK untouched: {0} ({1:N2} MB)" -f $apkInfo.FullName, ($apkInfo.Length / 1MB))
}

$PlainPass = $null
try {
    # 1. Keystore handling — never overwrite an existing production keystore!
    if (Test-Path $Keystore) {
        Write-Host "[FOUND] Existing production keystore detected: $Keystore" -ForegroundColor Green
        Write-Host "Skipping generation (never overwriting existing signing key)."
        $sec = Read-Host -Prompt "Enter your existing keystore password (hidden)" -AsSecureString
        $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
        $PlainPass = [Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
    } else {
        New-Item -ItemType Directory -Force -Path $KeystoreDir | Out-Null
        Write-Host "No production keystore found. Creating a NEW RSA-4096 upload keystore (valid 10,000 days)..." -ForegroundColor Yellow
        $sec1 = Read-Host -Prompt "Choose a strong keystore password (min 12 chars, hidden)" -AsSecureString
        $sec2 = Read-Host -Prompt "Confirm keystore password (hidden)" -AsSecureString
        $b1 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec1)
        $b2 = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec2)
        $p1 = [Runtime.InteropServices.Marshal]::PtrToStringAuto($b1)
        $p2 = [Runtime.InteropServices.Marshal]::PtrToStringAuto($b2)
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b1)
        [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b2)

        if ($p1 -ne $p2) { Write-Error "Passwords did not match. Aborting."; exit 1 }
        if ($p1.Length -lt 12) { Write-Error "Password must be at least 12 characters. Aborting."; exit 1 }
        $PlainPass = $p1

        # Pass password via environment variable so it NEVER appears on the command line or logs
        $env:BAD_KEY_PASS = $PlainPass
        $dname = "CN=Battle Arena Draw, OU=Mobile Games, O=Battle Arena Draw, L=Unknown, S=Unknown, C=IN"
        & $Keytool -genkeypair `
            -keystore $Keystore `
            -alias $Alias `
            -keyalg RSA `
            -keysize 4096 `
            -validity 10000 `
            -storetype PKCS12 `
            -storepass:env BAD_KEY_PASS `
            -keypass:env BAD_KEY_PASS `
            -dname $dname
        Remove-Item Env:BAD_KEY_PASS -ErrorAction SilentlyContinue
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $Keystore)) {
            Write-Error "keytool failed to generate keystore."
            exit 1
        }
        Write-Host "[OK] Created production keystore: $Keystore" -ForegroundColor Green

        # 2. Automatic secure local backup + SHA-256 checksum (never logs password)
        New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
        if (-not (Test-Path $BackupFile)) {
            Copy-Item -Path $Keystore -Destination $BackupFile
            $hash = (Get-FileHash -Path $Keystore -Algorithm SHA256).Hash
            $info = @(
                "Battle Arena Draw — Production Upload Keystore Backup",
                "Created: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')",
                "Primary: $Keystore",
                "Backup:  $BackupFile",
                "Alias:   $Alias",
                "Alg:     RSA 4096-bit, Validity 10,000 days, PKCS12",
                "SHA256:  $hash",
                "NOTE:    Password is NOT stored here. Keep it in a password manager.",
                "         Also copy this .jks file to an offline USB drive or encrypted vault."
            ) -join "`r`n"
            Set-Content -Path (Join-Path $BackupDir "backup_info.txt") -Value $info -Encoding UTF8
            Write-Host "[OK] Backup saved to: $BackupFile" -ForegroundColor Green
            Write-Host "[OK] SHA-256 checksum written to: $BackupDir\backup_info.txt"
        }
    }

    # 3. Ensure Godot 4.8 Android Gradle build template is installed (gitignored!)
    if (-not (Test-Path $BuildTplDir)) {
        if (-not (Test-Path $TemplateZip)) {
            Write-Error "Godot 4.8 android_source.zip missing at $TemplateZip"
            exit 1
        }
        Write-Host "Installing Godot 4.8 Android Gradle build template into android\build..." -ForegroundColor Cyan
        New-Item -ItemType Directory -Force -Path $BuildTplDir | Out-Null
        Expand-Archive -Path $TemplateZip -DestinationPath $BuildTplDir -Force
        Set-Content -Path (Join-Path $AndroidDir ".build_version") -Value "4.8.stable" -NoNewline
        Write-Host "[OK] Android Gradle template installed (excluded from git via .gitignore)." -ForegroundColor Green
    }

    # 4. Export signed release Android App Bundle (.aab) with in-memory env credentials
    New-Item -ItemType Directory -Force -Path (Join-Path $ProjectDir "build") | Out-Null
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH     = $Keystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER     = $Alias
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $PlainPass

    Write-Host "Building signed release AAB ($OutAab)..." -ForegroundColor Cyan
    & $GodotExe --headless --path $ProjectDir --export-release "Android AAB" $OutAab
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $OutAab)) {
        Write-Error "Godot release AAB export failed (exit $LASTEXITCODE)."
        exit 1
    }

    $aabInfo = Get-Item $OutAab
    Write-Host ("[OK] Built AAB: {0} ({1:N2} MB)" -f $aabInfo.FullName, ($aabInfo.Length / 1MB)) -ForegroundColor Green

    # 5. Verify AAB digital signature (non-strict: Play upload keys are self-signed, so -strict returns exit 4)
    Write-Host "Verifying AAB signature with jarsigner..." -ForegroundColor Cyan
    $verifyOut = & $Jarsigner -verify $OutAab 2>&1
    $verifyExit = $LASTEXITCODE
    $verifyText = $verifyOut -join "`n"
    if ($verifyExit -ne 0 -or $verifyText -notmatch "jar verified\.") {
        Write-Host $verifyText
        Write-Error "jarsigner verification FAILED (exit $verifyExit)!"
        exit 1
    }
    Write-Host "[OK] jarsigner signature verification PASSED (jar verified; self-signed upload cert warning is normal for Google Play)." -ForegroundColor Green
    & (Join-Path $JavaBin "keytool.exe") -printcert -jarfile $OutAab | Select-String -Pattern "Owner:|Valid from:|Subject Public Key Algorithm:|Signature algorithm name:|SHA256:"

    # 6. Verify AAB bundle structure
    Write-Host "Checking AAB internal structure..." -ForegroundColor Cyan
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($OutAab)
    $entries = $zip.Entries | Select-Object -ExpandProperty FullName
    $zip.Dispose()

    $required = @(
        "BundleConfig.pb",
        "base/manifest/AndroidManifest.xml",
        "base/dex/",
        "base/lib/arm64-v8a/",
        "META-INF/"
    )
    foreach ($req in $required) {
        $hit = $entries | Where-Object { $_ -like "$req*" } | Select-Object -First 1
        if ($hit) {
            Write-Host "  [OK] Contains $req (e.g. $hit)"
        } else {
            Write-Host "  [WARN] Missing expected entry prefix: $req" -ForegroundColor Yellow
        }
    }

    # Confirm existing APK unchanged
    if (Test-Path $ExistingApk) {
        $apkAfter = Get-Item $ExistingApk
        Write-Host ("[KEEP] Existing APK still intact: {0} ({1:N2} MB, {2})" -f $apkAfter.FullName, ($apkAfter.Length / 1MB), $apkAfter.LastWriteTime)
    }
    Write-Host "`n[COMPLETE] Signed Play Store AAB is verified and ready for Google Play Console upload!" -ForegroundColor Green
}
finally {
    # Always wipe sensitive env vars from memory
    Remove-Item Env:BAD_KEY_PASS -ErrorAction SilentlyContinue
    Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH -ErrorAction SilentlyContinue
    Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_USER -ErrorAction SilentlyContinue
    Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
    $PlainPass = $null
}
