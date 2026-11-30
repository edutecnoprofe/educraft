# Exporta EduCraft para web y deja exports/ lista para GitHub Pages.
# Uso:  .\export-web.ps1            (luego: git add -A; git commit; git push)
param(
    [string]$Godot = "D:\Godot\2D\GODOT\Godot_v4.6-stable_win64_console.exe"
)
$ErrorActionPreference = "Stop"
Set-Location $PSScriptRoot

if (-not (Test-Path $Godot)) { throw "No encuentro Godot en $Godot. Pásalo con -Godot <ruta>" }

Write-Host "Exportando a exports/ ..." -ForegroundColor Cyan
& $Godot --headless --path . --export-release Web exports/index.html | Out-Null
if ($LASTEXITCODE -ne 0) { throw "La exportación de Godot falló (código $LASTEXITCODE)" }

# El puente WebSerial no es un recurso de Godot: hay que copiarlo a mano
Copy-Item placa_bridge.js exports\ -Force
# Limpieza de restos del importador
Remove-Item exports\*.import, exports\*.tmp -ErrorAction SilentlyContinue

Write-Host "Listo. Prueba local:  python -m http.server 8765 --directory exports" -ForegroundColor Green
Write-Host "Publicar: haz commit y push de exports/ a main (GitHub Pages publica la rama main)." -ForegroundColor Green
