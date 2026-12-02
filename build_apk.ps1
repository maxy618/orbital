# build_apk.ps1 — single source of truth for versioning + Android export.
# Usage: pwsh build_apk.ps1 -Version 0.6.1
param(
  [Parameter(Mandatory=$true)][string]$Version
)
$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$godot = "C:\Users\maxim\AppData\Local\Godot\bin\Godot_v4.7.2-stable_win64_console.exe"
$aapt = "D:\android\sdk\build-tools\36.0.0\aapt.exe"

# versionCode: monotonic, derived from semver (major*10000 + minor*100 + patch)
$parts = $Version.Split('.')
$code = [int]$parts[0]*10000 + [int]$parts[1]*100 + [int]$parts[2]

# 1) project.godot config/version
$pg = Join-Path $root "project.godot"
(Get-Content $pg -Raw) -replace 'config/version="[^"]*"', "config/version=`"$Version`"" | Set-Content $pg

# 2) export_presets.cfg version/name + version/code (Android preset)
$ep = Join-Path $root "export_presets.cfg"
$txt = Get-Content $ep -Raw
$txt = $txt -replace 'version/code=\d+', "version/code=$code"
$txt = $txt -replace 'version/name="[^"]*"', "version/name=`"$Version`""
Set-Content $ep $txt

Write-Host "Building ORBITAL $Version (versionCode $code)"

# 3) export
$apk = Join-Path $root "build\orbital.apk"
New-Item -ItemType Directory -Force (Split-Path $apk) | Out-Null
& $godot --headless --path $root --export-debug "Android" $apk
if ($LASTEXITCODE -ne 0) { throw "Godot export failed" }

# 4) verify
if (Test-Path $aapt) {
  $badging = & $aapt dump badging $apk 2>&1 | Select-String "versionCode|versionName" | Select-Object -First 1
  Write-Host "APK: $badging"
}
Write-Host "OK: $apk"