<#
  respaldar-proyectos.ps1 - respalda proyectos locales en repos privados de GitHub.

  Por defecto SOLO ESCANEA. No toca nada, no sube nada. Revisa el informe y,
  si esta limpio, vuelve a correrlo con -Subir.

    .\respaldar-proyectos.ps1                 # escanear
    .\respaldar-proyectos.ps1 -Subir          # crear repos privados y subir

  Requiere gh (CLI de GitHub) solo para -Subir:
    winget install --id GitHub.cli -e
    gh auth login
#>
param(
  [string[]]$Proyectos = @('canva-auto','canva-web-post','blackbox-cli','pseint'),
  [string]$Base = "$env:USERPROFILE",
  [switch]$Subir
)

$ErrorActionPreference = "Stop"

# Archivos que NUNCA deben subirse, por nombre
$nombresPeligrosos = @('.env','.env.local','.env.production','.env.development',
                       'credentials.json','.credentials.json','id_rsa','id_ed25519',
                       'serviceAccount.json','.npmrc','.pypirc')
$extPeligrosas     = @('.pem','.key','.pfx','.p12','.keystore')

# Contenido que delata una credencial
$patron = 'AQ\.[A-Za-z0-9_\-]{20,}|AIza[0-9A-Za-z_\-]{20,}|sk-ant-[A-Za-z0-9_\-]{10,}|sk-[A-Za-z0-9]{32,}|gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|xox[baprs]-[A-Za-z0-9\-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}'
if ([string]::IsNullOrWhiteSpace($patron)) { throw "patron vacio: abortando por seguridad" }

# Carpetas que no se escanean ni se suben
$excluir = @('node_modules','.git','dist','build','.next','venv','.venv','__pycache__','vendor')

$gitignoreBase = @'
node_modules/
dist/
build/
.next/
__pycache__/
venv/
.venv/

.env
.env.*
*.pem
*.key
*.pfx
*.p12
credentials.json
serviceAccount.json

.DS_Store
Thumbs.db
'@

$informe = @()

foreach ($nombre in $Proyectos) {
  $ruta = Join-Path $Base $nombre
  Write-Host ""
  Write-Host "=== $nombre ===" -ForegroundColor Cyan

  if (-not (Test-Path $ruta)) {
    Write-Host "  no existe en $ruta - saltado" -ForegroundColor DarkGray
    $informe += [pscustomobject]@{ Proyecto=$nombre; Estado='NO EXISTE'; Hallazgos=0; Archivos=0 }
    continue
  }

  # --- inventario, saltando carpetas pesadas ---
  $archivos = Get-ChildItem $ruta -Recurse -File -Force -ErrorAction SilentlyContinue |
    Where-Object { $p = $_.FullName; -not ($excluir | Where-Object { $p -like "*\$_\*" -or $p -like "*/$_/*" }) }

  Write-Host ("  archivos revisables: {0}" -f $archivos.Count)

  # --- 1. archivos peligrosos por nombre ---
  $porNombre = $archivos | Where-Object {
    $nombresPeligrosos -contains $_.Name -or $extPeligrosas -contains $_.Extension
  }

  # --- 2. credenciales dentro del contenido ---
  $porContenido = @()
  $i = 0
  foreach ($a in $archivos) {
    $i++
    if ($i % 250 -eq 0) { Write-Host ("  escaneados: {0}/{1}" -f $i, $archivos.Count) -ForegroundColor DarkGray }
    if ($a.Length -gt 2MB) { continue }              # binarios y bundles: fuera
    try   { $txt = [System.IO.File]::ReadAllText($a.FullName) }
    catch { continue }
    if ($txt -match $patron) { $porContenido += $a }
  }

  $hallazgos = @($porNombre) + @($porContenido) | Select-Object -Unique

  if ($hallazgos.Count -gt 0) {
    Write-Host ("  ATENCION: {0} archivo(s) con posibles credenciales" -f $hallazgos.Count) -ForegroundColor Yellow
    $hallazgos | ForEach-Object { Write-Host ("    - {0}" -f $_.FullName.Replace($ruta,'.')) -ForegroundColor Yellow }
  } else {
    Write-Host "  sin credenciales detectadas" -ForegroundColor Green
  }

  $estado = if ($hallazgos.Count -gt 0) { 'REVISAR' } else { 'LIMPIO' }
  $informe += [pscustomobject]@{ Proyecto=$nombre; Estado=$estado; Hallazgos=$hallazgos.Count; Archivos=$archivos.Count }

  if (-not $Subir) { continue }

  if ($hallazgos.Count -gt 0) {
    Write-Host "  NO se sube: resuelve los hallazgos primero" -ForegroundColor Red
    continue
  }

  # --- preparar y subir ---
  Push-Location $ruta
  try {
    if (-not (Test-Path ".gitignore")) {
      Set-Content ".gitignore" $gitignoreBase -Encoding UTF8
      Write-Host "  .gitignore creado"
    }
    if (-not (Test-Path ".git")) { git init -q; Write-Host "  git init" }

    git add -A
    $pendiente = git diff --cached --name-only
    if ($pendiente) {
      git commit -q -m "Respaldo inicial del proyecto"
      Write-Host "  commit hecho"
    } else {
      Write-Host "  nada nuevo que commitear"
    }

    if (git remote 2>$null) {
      git push -u origin HEAD
      Write-Host "  subido al remoto existente" -ForegroundColor Green
    } else {
      gh repo create $nombre --private --source=. --push
      Write-Host "  repo privado creado y subido" -ForegroundColor Green
    }
  } finally { Pop-Location }
}

Write-Host ""
Write-Host "===== RESUMEN =====" -ForegroundColor Cyan
"{0,-18} {1,-10} {2,10} {3,10}" -f 'PROYECTO','ESTADO','HALLAZGOS','ARCHIVOS'
"{0,-18} {1,-10} {2,10} {3,10}" -f '------------------','----------','---------','--------'
foreach ($f in $informe) { "{0,-18} {1,-10} {2,10} {3,10}" -f $f.Proyecto,$f.Estado,$f.Hallazgos,$f.Archivos }
if (-not $Subir) {
  Write-Host "Esto fue solo un escaneo. Si todo sale LIMPIO, corre:  .\respaldar-proyectos.ps1 -Subir" -ForegroundColor Cyan
}
