# Instalación paso a paso

## 1. El paquete

```bash
uv tool install "graphifyy[sql,gemini,mcp]"     # o: pipx install "graphifyy[sql,gemini,mcp]"
```

Comprueba que quedó en el `PATH` — los hooks lo invocan por nombre:

```bash
graphify --version
```

## 2. El proyecto

Desde la raíz del proyecto:

```bash
graphify install --project     # skill + hooks en .claude/
graphify hook install          # post-commit, post-checkout y merge driver
```

Copia las plantillas de este repositorio:

```bash
# Linux / macOS
cp plantillas/.graphifyignore  /ruta/al/proyecto/.graphifyignore
cp plantillas/.mcp.json        /ruta/al/proyecto/.mcp.json
mkdir -p /ruta/al/proyecto/.claude/commands
cp claude/commands/docs.md     /ruta/al/proyecto/.claude/commands/docs.md
```

```powershell
# Windows
Copy-Item plantillas\.graphifyignore  C:\ruta\al\proyecto\.graphifyignore
Copy-Item plantillas\.mcp.json        C:\ruta\al\proyecto\.mcp.json
New-Item -ItemType Directory -Force   C:\ruta\al\proyecto\.claude\commands
Copy-Item claude\commands\docs.md     C:\ruta\al\proyecto\.claude\commands\docs.md
```

Pega la sección de `plantillas/CLAUDE.md` en el `CLAUDE.md` del proyecto, con su
bloque de `.gitignore`.

Revisa `.claude/settings.json`: si los hooks quedaron con una ruta absoluta,
cámbiala por `graphify` a secas (lección 6).

## 3. El setup global de Claude

```bash
cp claude/CLAUDE.md ~/.claude/CLAUDE.md                                    # Linux / macOS
```

```powershell
Copy-Item claude\CLAUDE.md $env:USERPROFILE\.claude\CLAUDE.md              # Windows
```

Si ya tienes contenido propio ahí, pega solo la sección de graphify.

## 4. Construir el grafo

Sin API key — cubre el código, no los documentos:

```bash
graphify update .
```

Con `GEMINI_API_KEY` — cubre además documentos e imágenes:

```bash
graphify extract . --backend gemini --token-budget 8000
graphify label . --backend gemini
graphify export wiki
```

El `--token-budget 8000` no es cosmético: con el valor por defecto el modelo omite
archivos en silencio (lección 3). Si la salida avisa de archivos que "produced no
nodes", repite la primera orden hasta que el aviso desaparezca.

## 5. Verificar

```bash
graphify hook status          # post-commit, post-checkout y merge driver instalados
graphify god-nodes            # los hubs deben ser simbolos reales del proyecto
graphify query "<pregunta en el idioma del codigo>"
```

Y que graphify no se haya indexado a sí mismo — debe dar 0:

```bash
python3 -c "import json;g=json.load(open('graphify-out/graph.json'));print(len([x for x in g['nodes'] if 'graphify-out' in (x.get('source_file') or '')]))"
```

El servidor MCP aparece en Claude Code al reabrir el proyecto, con las herramientas
`query_graph`, `god_nodes`, `shortest_path`, `get_community` y las demás.
