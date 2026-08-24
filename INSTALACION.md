# Instalación paso a paso

El camino corto es `./instalar.sh /ruta/al/proyecto` (o `.\instalar.ps1` en Windows).
Esto es lo que hace ese script, por si prefieres hacerlo a mano o entender qué toca.

## 0. Python (Windows)

`graphify` es un paquete de Python. En Windows **Python no viene instalado**, y sin
él `pip` y `py` no existen. Compruébalo:

```powershell
python --version
```

Si no responde (o se abre la Microsoft Store, que es lo que hace Windows cuando
`python` no existe):

```powershell
winget install --id Python.Python.3.13 -e
```

**Cierra PowerShell y ábrelo de nuevo** — el instalador escribe en el PATH y la
ventana abierta no lo ve.

Luego instala `pipx`, que evita el segundo muro (que `graphify.exe` acabe en una
carpeta fuera del PATH):

```powershell
python -m pip install --user pipx
python -m pipx ensurepath
```

**Cierra y abre PowerShell otra vez.** Ahora ya puedes seguir con el paso 1 usando
`pipx install` en lugar de `pip install`.

Alternativa en un solo reinicio: [uv](https://docs.astral.sh/uv/), que se descarga
su propio Python. En macOS y Linux `pip` ya existe y este paso sobra.

## 1. El paquete

El README oficial recomienda:

```bash
pip install graphifyy && graphify install
```

Este kit recomienda añadir los extras:

```bash
pip install "graphifyy[sql,gemini,mcp]" && graphify install
```

| Extra | Sin él |
|---|---|
| `sql` | `tree_sitter_sql not installed` — los `.sql` no aportan nada al grafo |
| `gemini` | Sin backend rápido para extracción semántica ni nombrado de comunidades |
| `mcp` | `ModuleNotFoundError: No module named 'mcp'`. Ojo: `graphify-mcp` **se instala igual**; el error solo aparece al ejecutarlo |

En macOS con `externally-managed-environment`, o en Windows si `graphify` no se
reconoce, usa `pipx install "graphifyy[sql,gemini,mcp]"`. En Windows también sirve
añadir `%APPDATA%\Python\Python3xx\Scripts` al PATH.

Comprueba que quedó accesible por nombre — los hooks lo invocan así:

```bash
graphify --version
```

## 2. El grafo — la vía oficial

Abre Claude Code en el directorio del proyecto y escribe:

```
/graphify .
```

Con eso ya tienes grafo, sin API key: la extracción semántica de documentos e
imágenes la hace el propio agente. Para la wiki navegable:

```
/graphify . --wiki
```

## 3. El grafo — la vía headless

Útil en CI, en scripts, o para no gastar contexto de la sesión. Requiere
`GEMINI_API_KEY` en el entorno:

```bash
graphify extract . --backend gemini --token-budget 8000
graphify extract . --backend gemini --token-budget 8000   # 2a pasada
graphify label . --backend gemini
graphify export wiki
```

El `--token-budget 8000` no es cosmético: con el valor por defecto el modelo omite
archivos en silencio. La segunda pasada es deliberada — la extracción incremental
reintenta solo los que faltaron y respeta la caché. Si el aviso *"produced no
nodes"* sigue apareciendo, repite.

Para dejar la key fija en Windows:

```powershell
setx GEMINI_API_KEY "tu-clave"
```

## 4. Automatizar y proteger

```bash
graphify hook install     # post-commit y post-checkout: reconstruyen el grafo solos
```

Copia las plantillas al proyecto:

```bash
cp plantillas/.graphifyignore  /ruta/al/proyecto/.graphifyignore
cp plantillas/.mcp.json        /ruta/al/proyecto/.mcp.json
mkdir -p /ruta/al/proyecto/.claude/commands
cp claude/commands/docs.md     /ruta/al/proyecto/.claude/commands/docs.md
```

Pega la sección de `plantillas/CLAUDE.md` en el `CLAUDE.md` del proyecto, con su
bloque de `.gitignore`.

Revisa `.claude/settings.json`: `graphify install --project` escribe ahí la **ruta
absoluta** del binario, que solo existe en tu máquina. Déjalo como `graphify` a
secas.

## 5. El setup global de Claude

```bash
cp claude/CLAUDE.md ~/.claude/CLAUDE.md                          # Linux, macOS
```

```powershell
Copy-Item claude\CLAUDE.md $env:USERPROFILE\.claude\CLAUDE.md    # Windows
```

Si ya tienes contenido propio ahí, pega solo la sección de graphify.

## 6. Verificar

```bash
graphify hook status          # post-commit, post-checkout y merge driver instalados
graphify god-nodes            # los hubs deben ser simbolos reales del proyecto
graphify query "<pregunta en el idioma del codigo>"
```

Y que graphify no se haya indexado a sí mismo — debe dar **0**:

```bash
python3 -c "import json;g=json.load(open('graphify-out/graph.json'));print(len([x for x in g['nodes'] if 'graphify-out' in (x.get('source_file') or '')]))"
```

El servidor MCP aparece en Claude Code al reabrir el proyecto, con `query_graph`,
`god_nodes`, `shortest_path`, `get_community` y las demás.

## 7. Mantener

```
/graphify . --update      # re-extraer solo lo que cambio
/graphify . --watch       # sincronizacion continua
/docs                     # el comando de este kit: reindexa, verifica y regenera la wiki
```

Tras modificar **código**, el hook post-commit ya lo hace solo. Tras cambiar
**documentación**, hace falta reindexar: el hook es AST puro y no toca los `.md`.
