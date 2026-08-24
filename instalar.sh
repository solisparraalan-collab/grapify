#!/usr/bin/env bash
# Instala graphify como gestor de documentacion en un proyecto.
#   ./instalar.sh /ruta/al/proyecto
set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DESTINO="${1:-}"

if [ -z "$DESTINO" ]; then
  echo "uso: $0 /ruta/al/proyecto" >&2; exit 1
fi
if [ ! -d "$DESTINO" ]; then
  echo "error: no existe el directorio $DESTINO" >&2; exit 1
fi
DESTINO="$(cd "$DESTINO" && pwd)"

if ! command -v graphify >/dev/null 2>&1; then
  echo "error: 'graphify' no esta en el PATH." >&2
  echo "  uv tool install \"graphifyy[sql,gemini,mcp]\"   # o pipx" >&2
  exit 1
fi

echo "==> Instalando skill y hooks de Claude en $DESTINO"
( cd "$DESTINO" && graphify install --project >/dev/null && graphify hook install >/dev/null )

echo "==> Copiando plantillas"
cp "$KIT/plantillas/.graphifyignore" "$DESTINO/.graphifyignore"
cp "$KIT/plantillas/.mcp.json"       "$DESTINO/.mcp.json"
mkdir -p "$DESTINO/.claude/commands"
cp "$KIT/claude/commands/docs.md"    "$DESTINO/.claude/commands/docs.md"

echo "==> Quitando la ruta absoluta de los hooks (leccion 6)"
python3 - "$DESTINO/.claude/settings.json" <<'PY'
import json, re, sys
p = sys.argv[1]
with open(p, encoding="utf-8") as f:
    cfg = json.load(f)
for grupo in cfg.get("hooks", {}).values():
    for entrada in grupo:
        for h in entrada.get("hooks", []):
            h["command"] = re.sub(r"^\S*[/\\]graphify(\.exe)?\s", "graphify ", h.get("command", ""))
with open(p, "w", encoding="utf-8") as f:
    json.dump(cfg, f, indent=2, ensure_ascii=False)
    f.write("\n")
PY

echo "==> Anadiendo la regla de .gitignore"
if ! grep -q "graphify-out" "$DESTINO/.gitignore" 2>/dev/null; then
  cat >> "$DESTINO/.gitignore" <<'GI'

# graphify: solo se versiona la wiki. GRAPH_REPORT.md, graph.json, graph.html y
# la cache los regenera el hook post-commit y ensuciarian el arbol en cada commit.
/graphify-out/*
!/graphify-out/wiki/
GI
fi

echo "==> Construyendo el grafo"
cd "$DESTINO"
if [ -n "${GEMINI_API_KEY:-}${GOOGLE_API_KEY:-}" ]; then
  echo "    (con Gemini: incluye documentos e imagenes)"
  graphify extract . --backend gemini --token-budget 8000
  graphify extract . --backend gemini --token-budget 8000   # 2a pasada: reintenta omitidos
  graphify label . --backend gemini
  graphify export wiki
else
  echo "    (sin GEMINI_API_KEY: solo codigo. Usa /graphify para los documentos)"
  graphify update .
fi

echo "==> Verificando"
basura=$(python3 -c "import json;g=json.load(open('graphify-out/graph.json'));print(len([x for x in g['nodes'] if 'graphify-out' in (x.get('source_file') or '')]))")
if [ "$basura" != "0" ]; then
  echo "    FALLO: $basura nodos con origen en graphify-out/ (revisa .graphifyignore)" >&2
  exit 1
fi
echo "    nodos basura: 0  OK"
graphify hook status
echo
echo "Listo. Pega la seccion de $KIT/plantillas/CLAUDE.md en el CLAUDE.md del proyecto."
