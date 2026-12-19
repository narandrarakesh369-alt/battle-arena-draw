# Battle Arena Draw — Android Debug APK Build Helper (Godot 4)
# Usage: .\tools\build_android_apk.ps1
# Note: Requires Godot 4 + matching Android export templates + JDK 17 + Android SDK 34.

$ErrorActionPreference = "Stop"
$ProjectRoot = Split-Path -Parent $PSScriptRoot
$OutputApk = Join-Path $ProjectRoot "build\BattleArenaDraw.apk"

Write-Host "=== Battle Arena Draw — Android Export Check ==="

# 1. Locate Godot 4 binary (PATH first, then WinGet package directory)
$GodotBin = Get-Command godot, godot4, godot_console -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source
if (-not $GodotBin) {
    $WinGetGodot = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Filter "*Godot*console.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
    if ($WinGetGodot) { $GodotBin = $WinGetGodot }
}
if (-not $GodotBin) {
    Write-Host "[MISSING] Godot 4 is not installed or not on PATH." -ForegroundColor Red
    Write-Host "Install with: winget install --id GodotEngine.GodotEngine --exact"
    exit 1
}
Write-Host "[OK] Godot: $GodotBin"

# 2. Check Java JDK 17
if (-not $env:JAVA_HOME -or -not (Test-Path "$env:JAVA_HOME\bin\java.exe")) {
    Write-Host "[MISSING] JAVA_HOME is not set to a valid JDK 17 directory." -ForegroundColor Red
    exit 1
}
Write-Host "[OK] JAVA_HOME: $env:JAVA_HOME"

# 3. Check Android SDK
$SdkPath = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { $env:ANDROID_SDK_ROOT }
if (-not $SdkPath -or -not (Test-Path "$SdkPath\platforms\android-34")) {
    Write-Host "[MISSING] Android SDK platform android-34 not found." -ForegroundColor Red
    exit 1
}
Write-Host "[OK] Android SDK: $SdkPath"

# 4. Check Godot Android export templates
$TemplatesRoot = Join-Path $env:APPDATA "Godot\export_templates"
if (-not (Test-Path $TemplatesRoot) -or -not (Get-ChildItem $TemplatesRoot -Recurse -Filter "android_*.apk" -ErrorAction SilentlyContinue)) {
    Write-Host "[MISSING] Godot Android export templates not found under $TemplatesRoot." -ForegroundColor Red
    Write-Host "Open Godot -> Editor -> Manage Export Templates -> Download and Install."
    exit 1
}
Write-Host "[OK] Export templates found in $TemplatesRoot"

# 5. Ensure build directory exists and run export
New-Item -ItemType Directory -Force (Split-Path -Parent $OutputApk) | Out-Null
Write-Host "Running headless Android debug export..."
& $GodotBin --headless --path $ProjectRoot --export-debug "Android" $OutputApk

if ($LASTEXITCODE -ne 0 -or -not (Test-Path $OutputApk)) {
    Write-Host "[FAILED] APK export did not produce $OutputApk (exit code $LASTEXITCODE)." -ForegroundColor Red
    exit 1
}

$SizeMb = [math]::Round((Get-Item $OutputApk).Length / 1MB, 2)
Write-Host "[SUCCESS] Built APK: $OutputApk ($SizeMb MB)" -ForegroundColor Green
