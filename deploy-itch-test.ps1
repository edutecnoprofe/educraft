# ======= DEPLOY TO ITCH.IO - EduCraft-test =======
# Exporta EduCraft a HTML5 y sube a:
# https://edutecnoprofe.itch.io/educraft-test

$PROJECT_DIR   = "C:\Users\eduna\Documents\plataformas-html-5"
$EXPORT_PRESET = "Web"
$EXPORT_DIR    = "$PROJECT_DIR\exports"
$EXPORT_HTML   = "$EXPORT_DIR\index.html"
$ITCH_TARGET   = "edutecnoprofe/educraft-test:html5"

# --- OPTION A: Desktop ---
$GODOT_EXE_A  = "D:\Godot\GODOT\Godot_v4.6-stable_win64.exe"
$BUTLER_EXE_A = "D:\Godot\GODOT\butler-windows-amd64\butler.exe"

# --- OPTION B: Laptop ---
$GODOT_EXE_B  = "C:\Users\eduna\Videos\Godot_v4.6.2-stable_win64.exe"
$BUTLER_EXE_B = "C:\Users\eduna\Videos\butler-windows-amd64\butler.exe"

# Auto-detect machine
if (Test-Path $GODOT_EXE_A) {
    $GODOT_EXE  = $GODOT_EXE_A
    $BUTLER_EXE = $BUTLER_EXE_A
} else {
    $GODOT_EXE  = $GODOT_EXE_B
    $BUTLER_EXE = $BUTLER_EXE_B
}

Write-Host "Godot:  $GODOT_EXE"  -ForegroundColor DarkGray
Write-Host "Butler: $BUTLER_EXE" -ForegroundColor DarkGray
Write-Host "Target: $ITCH_TARGET" -ForegroundColor DarkGray

# ── STEP 1: Clean ────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "=== STEP 1: Cleaning export folder ===" -ForegroundColor Cyan
Remove-Item -Path "$EXPORT_DIR\*" -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $EXPORT_DIR | Out-Null

# ── STEP 2: Export HTML5 from Godot ──────────────────────────────────────────
Write-Host "=== STEP 2: Exporting HTML5 from Godot ===" -ForegroundColor Cyan

$proc = Start-Process -FilePath $GODOT_EXE `
    -ArgumentList "--headless", "--path", "`"$PROJECT_DIR`"", "--export-release", $EXPORT_PRESET, "`"$EXPORT_HTML`"" `
    -Wait -PassThru `
    -RedirectStandardOutput "$env:TEMP\godot_export.log" `
    -RedirectStandardError  "$env:TEMP\godot_export_err.log"

Get-Content "$env:TEMP\godot_export.log"     -ErrorAction SilentlyContinue
Get-Content "$env:TEMP\godot_export_err.log" -ErrorAction SilentlyContinue

if ($proc.ExitCode -ne 0) { Write-Error "Godot export failed (exit $($proc.ExitCode))!"; exit 1 }
Write-Host "Export OK — $((Get-ChildItem $EXPORT_DIR).Count) files generated." -ForegroundColor Green

# ── STEP 3: Deploy to itch.io via Butler ─────────────────────────────────────
Write-Host "=== STEP 3: Deploying to itch.io via Butler ===" -ForegroundColor Cyan
& $BUTLER_EXE push $EXPORT_DIR $ITCH_TARGET
if ($LASTEXITCODE -ne 0) { Write-Error "Butler push failed!"; exit 1 }

Write-Host ""
Write-Host "=== DONE! ===" -ForegroundColor Green
Write-Host ">>> https://edutecnoprofe.itch.io/educraft-test" -ForegroundColor Yellow
