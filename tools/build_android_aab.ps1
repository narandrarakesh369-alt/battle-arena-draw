# Builds a signed Android App Bundle (.aab) for Google Play Store upload using Godot 4.8.
# Requires a private release upload keystore (NEVER commit .jks/.keystore files!).
#
# Usage:
#   $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = "C:\secure\battle_arena_upload.jks"
#   $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = "upload"
#   $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = "<your-password>"
#   powershell -ExecutionPolicy Bypass -File tools\build_android_aab.ps1

$ErrorActionPreference = "Stop"

$ProjectDir = Split-Path -Parent $PSScriptRoot
$OutPath = Join-Path $ProjectDir "build\BattleArenaDraw.aab"
New-Item -ItemType Directory -Force -Path (Join-Path $ProjectDir "build") | Out-Null

# Locate Godot 4.8 console executable
$GodotExe = $env:GODOT_EXE
if (-not $GodotExe -or -not (Test-Path $GodotExe)) {
    $GodotCmd = Get-Command godot -ErrorAction SilentlyContinue
    if ($GodotCmd) { $GodotExe = $GodotCmd.Source }
}
if (-not $GodotExe -or -not (Test-Path $GodotExe)) {
    $WingetPath = Get-ChildItem -Path "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "Godot_v*_console.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($WingetPath) { $GodotExe = $WingetPath.FullName }
}
if (-not $GodotExe -or -not (Test-Path $GodotExe)) {
    Write-Error "Godot 4 console executable not found."
    exit 1
}

if (-not $env:JAVA_HOME -and (Test-Path "C:\Users\user\AppData\Local\jdk-17\jdk-17.0.20.1+1")) {
    $env:JAVA_HOME = "C:\Users\user\AppData\Local\jdk-17\jdk-17.0.20.1+1"
}
if (-not $env:ANDROID_HOME -and (Test-Path "$env:LOCALAPPDATA\Android\Sdk")) {
    $env:ANDROID_HOME = "$env:LOCALAPPDATA\Android\Sdk"
}

if (-not $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH -or -not (Test-Path $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH)) {
    Write-Host "[BLOCKED] Set GODOT_ANDROID_KEYSTORE_RELEASE_PATH, GODOT_ANDROID_KEYSTORE_RELEASE_USER, and GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD before building a Play Store release AAB." -ForegroundColor Yellow
    Write-Host "Generate a keystore once with:"
    Write-Host '  keytool -genkeypair -v -keystore battle_arena_upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000'
    exit 2
}

Write-Host "=== Battle Arena Draw — Android AAB Release Export ==="
Write-Host "[OK] Godot: $GodotExe"
Write-Host "[OK] Keystore: $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH"

& $GodotExe --headless --path $ProjectDir --export-release "Android AAB" $OutPath
if ($LASTEXITCODE -ne 0) {
    Write-Error "Godot AAB export failed with exit code $LASTEXITCODE"
    exit $LASTEXITCODE
}

if (Test-Path $OutPath) {
    $mb = [math]::Round((Get-Item $OutPath).Length / 1MB, 2)
    Write-Host "[SUCCESS] Built signed AAB: $OutPath ($mb MB)" -ForegroundColor Green
} else {
    Write-Error "Export finished without producing $OutPath"
    exit 1
}
