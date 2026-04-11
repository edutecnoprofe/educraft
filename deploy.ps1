$PROJECT_DIR   = "c:\Users\eduna\Documents\spritesheet checker"
$GODOT_EXE     = "D:\Godot\GODOT\Godot_v4.6-stable_win64.exe"
$EXPORT_PRESET = "Web"
$EXPORT_DIR    = "$PROJECT_DIR\exports"
$EXPORT_HTML   = "$EXPORT_DIR\index.html"

Write-Host "=== PASO 1: Limpiando antigua exportacion ===" -ForegroundColor Cyan
Remove-Item -Path "$EXPORT_DIR\*" -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $EXPORT_DIR | Out-Null

Write-Host "=== PASO 2: Exportando a HTML5 desde Godot ===" -ForegroundColor Cyan
$proc = Start-Process -FilePath $GODOT_EXE `
    -ArgumentList "--headless", "--path", "`"$PROJECT_DIR`"", "--export-release", $EXPORT_PRESET, "`"$EXPORT_HTML`"" `
    -Wait -PassThru `
    -RedirectStandardOutput "$env:TEMP\godot_export.log" `
    -RedirectStandardError  "$env:TEMP\godot_export_err.log"
Get-Content "$env:TEMP\godot_export.log"   -ErrorAction SilentlyContinue
Get-Content "$env:TEMP\godot_export_err.log" -ErrorAction SilentlyContinue

if ($proc.ExitCode -ne 0) { 
    Write-Error "Error al exportar Godot (codigo $($proc.ExitCode))"
    exit 1 
}

Write-Host "Exportacion OK. Archivos listos en $EXPORT_DIR" -ForegroundColor Green

Write-Host "=== PASO 3: Levantando servidor local ===" -ForegroundColor Cyan
Write-Host "Levantando Python web server..."

# Let background command handle it.
python local_server.py
