# Deploy to itch.io (Godot HTML5)
---
description: Export Godot project to HTML5, zip it, and deploy to itch.io automatically
---

## Prerequisites (run once manually if not done)

Before using this workflow, ensure the following are configured:

### 1. Godot executable path
**Option A (Desktop/Office):**
```
D:\Godot\GODOT\Godot_v4.6-stable_win64.exe
```
**Option B (Laptop/Home):**
```
C:\Users\eduna\Videos\Godot_v4.6.2-stable_win64.exe
```

### 2. Butler
**Option A (Desktop/Office):**
```
D:\Godot\GODOT\butler-windows-amd64\butler.exe
```
**Option B (Laptop/Home):**
```
C:\Users\eduna\Videos\butler-windows-amd64\butler.exe
```

### 3. Butler login (run once)
```powershell
& "D:\Godot\GODOT\butler-windows-amd64\butler.exe" login
```
This opens a browser to authenticate with your itch.io account.

### 4. Your itch.io game slug
The game page URL on itch.io is: `https://YOUR_USERNAME.itch.io/YOUR_GAME_SLUG`
The deploy target is: `YOUR_USERNAME/YOUR_GAME_SLUG:html5`

---

## Workflow Steps

### Step 1 — Set configuration variables

Before running, confirm these variables are correct for this project:

```powershell
# ---- CONFIGURATION ----
$PROJECT_DIR   = "c:\Users\eduna\Documents\plataformas-html-5"

# Uncomment the appropriate paths for your current machine:
# --- OPTION A: Desktop ---
# $GODOT_EXE     = "D:\Godot\GODOT\Godot_v4.6-stable_win64.exe"
# $BUTLER_EXE    = "D:\Godot\GODOT\butler-windows-amd64\butler.exe"

# --- OPTION B: Laptop ---
$GODOT_EXE     = "C:\Users\eduna\Videos\Godot_v4.6.2-stable_win64.exe"
$BUTLER_EXE    = "C:\Users\eduna\Videos\butler-windows-amd64\butler.exe"

$EXPORT_PRESET = "Web"
$EXPORT_DIR    = "$PROJECT_DIR\exports"
$ZIP_PATH      = "$PROJECT_DIR\exports\html5_build.zip"
$ITCH_TARGET   = "edutecnoprofe/spritesheet-checker:html5"
# -----------------------
```

> **Note:** Update `$GODOT_EXE`, `$BUTLER_EXE`, and `$ITCH_TARGET` to match your actual paths and itch.io game slug.
> The Godot export preset name (`$EXPORT_PRESET = "Web"`) matches the preset defined in `export_presets.cfg`.

---

### Step 2 — Clean and export HTML5 from Godot

```powershell
$PROJECT_DIR   = "c:\Users\eduna\Documents\spritesheet checker"
$GODOT_EXE     = "D:\Godot\GODOT\Godot_v4.6-stable_win64.exe"
$EXPORT_PRESET = "Web"
$EXPORT_DIR    = "$PROJECT_DIR\exports"
$EXPORT_HTML   = "$EXPORT_DIR\index.html"

# Clean old export
Remove-Item -Path "$EXPORT_DIR\*" -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $EXPORT_DIR | Out-Null

# Export headless
Write-Host "Exporting Godot project to HTML5..."
& $GODOT_EXE --headless --path $PROJECT_DIR --export-release $EXPORT_PRESET $EXPORT_HTML
Write-Host "Export complete. Files in: $EXPORT_DIR"
```

---

### Step 3 — Zip the exported files

```powershell
$EXPORT_DIR = "c:\Users\eduna\Documents\spritesheet checker\exports"
$ZIP_PATH   = "c:\Users\eduna\Documents\spritesheet checker\exports\html5_build.zip"

Remove-Item -Path $ZIP_PATH -Force -ErrorAction SilentlyContinue
Compress-Archive -Path "$EXPORT_DIR\*" -DestinationPath $ZIP_PATH -CompressionLevel Optimal
Write-Host "ZIP created: $ZIP_PATH"
```

---

### Step 4 — Deploy to itch.io with Butler

Butler handles everything: upload, versioning, and marking it as playable (executable).

```powershell
$BUTLER_EXE  = "D:\Godot\GODOT\butler-windows-amd64\butler.exe"
$EXPORT_DIR  = "c:\Users\eduna\Documents\spritesheet checker\exports"
$ITCH_TARGET = "edutecnoprofe/spritesheet-checker:html5"

# Butler pushes the FOLDER directly (not the zip), which is best for HTML5
# It creates/updates the html5 channel and marks it as playable in-browser
Write-Host "Deploying to itch.io: $ITCH_TARGET"
& $BUTLER_EXE push $EXPORT_DIR $ITCH_TARGET
Write-Host "Deploy complete! Check https://itch.io/dashboard"
```

> **Note:** Butler pushes the **folder** directly (not the zip). It automatically diffs uploads
> for fast incremental updates. The `html5` channel is automatically treated as an in-browser
> playable game on itch.io — no manual "mark as executable" needed when using butler.

---

## Combined One-Shot Script

You can run all steps at once by asking me to run the deploy script:

```powershell
# ======= DEPLOY TO ITCH.IO - ALL IN ONE =======
$PROJECT_DIR   = "c:\Users\eduna\Documents\spritesheet checker"
$GODOT_EXE     = "D:\Godot\GODOT\Godot_v4.6-stable_win64.exe"
$EXPORT_PRESET = "Web"
$EXPORT_DIR    = "$PROJECT_DIR\exports"
$EXPORT_HTML   = "$EXPORT_DIR\index.html"
$BUTLER_EXE    = "D:\Godot\GODOT\butler-windows-amd64\butler.exe"
$ITCH_TARGET   = "edutecnoprofe/spritesheet-checker:html5"

Write-Host "=== STEP 1: Cleaning export folder ===" -ForegroundColor Cyan
Remove-Item -Path "$EXPORT_DIR\*" -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $EXPORT_DIR | Out-Null

Write-Host "=== STEP 2: Exporting HTML5 from Godot ===" -ForegroundColor Cyan
# Use Start-Process -Wait so PowerShell waits for Godot to fully finish
$proc = Start-Process -FilePath $GODOT_EXE `
    -ArgumentList "--headless", "--path", "`"$PROJECT_DIR`"", "--export-release", $EXPORT_PRESET, "`"$EXPORT_HTML`"" `
    -Wait -PassThru `
    -RedirectStandardOutput "$env:TEMP\godot_export.log" `
    -RedirectStandardError  "$env:TEMP\godot_export_err.log"
Get-Content "$env:TEMP\godot_export.log"   -ErrorAction SilentlyContinue
Get-Content "$env:TEMP\godot_export_err.log" -ErrorAction SilentlyContinue
if ($proc.ExitCode -ne 0) { Write-Error "Godot export failed (exit $($proc.ExitCode))!"; exit 1 }
Write-Host "Export OK — $(( Get-ChildItem $EXPORT_DIR ).Count) files generated." -ForegroundColor Green

Write-Host "=== STEP 3: Deploying to itch.io via Butler ===" -ForegroundColor Cyan
& $BUTLER_EXE push $EXPORT_DIR $ITCH_TARGET
if ($LASTEXITCODE -ne 0) { Write-Error "Butler push failed!"; exit 1 }

Write-Host "=== DONE! Game deployed to itch.io ===" -ForegroundColor Green
Write-Host ">>> https://edutecnoprofe.itch.io/spritesheet-checker" -ForegroundColor Yellow
```

---

## Troubleshooting

| Problem | Solution |
|---|---|
| `Godot not found` | Update `$GODOT_EXE` to the actual path of your Godot executable |
| `Butler not found` | Update `$BUTLER_EXE` or add butler to your system PATH |
| `Butler not authenticated` | Run `butler login` manually once |
| `Export template missing` | In Godot Editor: Editor > Export > Manage Export Templates > Download |
| `Game not playable in browser` | Make sure the itch.io channel name is `html5` and the game page has "Kind of project" set to "HTML" |
| `CORS / SharedArrayBuffer error` | On the itch.io game page, enable "SharedArrayBuffer support" in the embed options |
