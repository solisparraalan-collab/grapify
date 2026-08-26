# Instala graphify como gestor de documentacion en un proyecto.
#   .\instalar.ps1 C:\ruta\al\proyecto
param([Parameter(Mandatory=$true)][string]$Destino)

$ErrorActionPreference = "Stop"
$Kit = Split-Path -Parent $MyInvocation.MyCommand.Path

if (-not (Test-Path $Destino)) { throw "no existe el directorio $Destino" }
$Destino = (Resolve-Path $Destino).Path

if (-not (Get-Command graphify -ErrorAction SilentlyContinue)) {
  Write-Error @"
'graphify' no esta en el PATH.
  pip install "graphifyy[sql,gemini,mcp]"
Si sigue sin reconocerse, anade la carpeta Scripts de Python al PATH
(%APPDATA%\Python\Python3xx\Scripts) o usa: pipx install "graphifyy[sql,gemini,mcp]"
"@
  exit 1
}

Write-Host "==> Instalando skill de Claude en $Destino"
Push-Location $Destino
graphify install --project | Out-Null
if (Test-Path "$Destino\.git") {
  graphify hook install | Out-Null
  Write-Host "    hooks de git instalados"
} else {
  Write-Host "    AVISO: no es un repositorio git, se omiten los hooks post-commit." -ForegroundColor Yellow
  Write-Host "    El grafo NO se reconstruira solo. Para activarlo: git init; graphify hook install" -ForegroundColor Yellow
}
Pop-Location

Write-Host "==> Copiando plantillas"
$BaseUrl = "https://raw.githubusercontent.com/solisparraalan-collab/grapify/main"
New-Item -ItemType Directory -Force -Path "$Destino\.claude\commands" | Out-Null

# Si el script se descargo suelto, no hay plantillas al lado: se bajan.
function Traer($relativo, $destinoArchivo) {
  $local = Join-Path $Kit ($relativo -replace '/','\')
  if (Test-Path $local) { Copy-Item $local $destinoArchivo -Force }
  else {
    Write-Host "    descargando $relativo"
    Invoke-RestMethod "$BaseUrl/$relativo" -OutFile $destinoArchivo
  }
}
Traer "plantillas/.graphifyignore" "$Destino\.graphifyignore"
Traer "plantillas/.mcp.json"       "$Destino\.mcp.json"
Traer "claude/commands/docs.md"    "$Destino\.claude\commands\docs.md"

Write-Host "==> Quitando la ruta absoluta de los hooks (leccion 6)"
$ajustes = "$Destino\.claude\settings.json"
$cfg = Get-Content $ajustes -Raw | ConvertFrom-Json
foreach ($grupo in $cfg.hooks.PSObject.Properties.Value) {
  foreach ($entrada in $grupo) {
    foreach ($h in $entrada.hooks) {
      $h.command = $h.command -replace '^\S*[/\\]graphify(\.exe)?\s', 'graphify '
    }
  }
}
$cfg | ConvertTo-Json -Depth 20 | Set-Content $ajustes -Encoding UTF8

Write-Host "==> Anadiendo la regla de .gitignore"
$gitignore = "$Destino\.gitignore"
if (-not (Test-Path $gitignore) -or -not (Select-String -Path $gitignore -Pattern "graphify-out" -Quiet)) {
  Add-Content $gitignore @"

# graphify: solo se versiona la wiki. GRAPH_REPORT.md, graph.json, graph.html y
# la cache los regenera el hook post-commit y ensuciarian el arbol en cada commit.
/graphify-out/*
!/graphify-out/wiki/
"@
}

Write-Host "==> Construyendo el grafo"
Push-Location $Destino
if ($env:GEMINI_API_KEY -or $env:GOOGLE_API_KEY) {
  Write-Host "    (con Gemini: incluye documentos e imagenes)"
  graphify extract . --backend gemini --token-budget 8000
  graphify extract . --backend gemini --token-budget 8000   # 2a pasada: reintenta omitidos
  graphify label . --backend gemini
  graphify export wiki
} else {
  Write-Host "    (sin GEMINI_API_KEY: solo codigo. Usa /graphify . para los documentos)"
  graphify update .
}

Write-Host "==> Verificando"
$basura = python -c "import json;g=json.load(open('graphify-out/graph.json'));print(len([x for x in g['nodes'] if 'graphify-out' in (x.get('source_file') or '')]))"
if ($basura -ne "0") {
  Write-Error "FALLO: $basura nodos con origen en graphify-out/ (revisa .graphifyignore)"
  Pop-Location; exit 1
}
Write-Host "    nodos basura: 0  OK"
if (Test-Path "$Destino\.git") { graphify hook status }
Pop-Location

Write-Host ""
Write-Host "Listo. Pega la seccion de $Kit\plantillas\CLAUDE.md en el CLAUDE.md del proyecto."
