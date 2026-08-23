# graphify — gestor principal de documentación

- **graphify** (`~/.claude/skills/graphify/SKILL.md`) — cualquier entrada a grafo de
  conocimiento. Trigger: `/graphify`.
- Cuando el usuario escriba `/graphify`, usa el skill instalado antes de nada.

graphify es el gestor de documentación por defecto en todos los proyectos.

## En un proyecto que ya tiene grafo

Existe `graphify-out/graph.json`. Antes de leer archivos en crudo o hacer grep,
en este orden:

1. `query_graph` (MCP, si el proyecto trae `.mcp.json`) o `graphify query "<pregunta>"`.
   Relaciones entre dos cosas: `shortest_path` / `graphify path "A" "B"`.
   Un concepto concreto: `graphify explain "<X>"`.
2. `graphify-out/wiki/index.md` → el artículo de la comunidad que corresponda.
3. `graphify-out/GRAPH_REPORT.md`, solo para revisión de arquitectura amplia.
4. Los archivos fuente, ya orientado por lo anterior.

Consulta en el idioma en que está escrito el código: si los símbolos están en
español, una pregunta en inglés no encuentra nodos.

La wiki es salida generada y no se edita a mano. Tras cambiar documentación,
reindexa; tras cambiar código, `graphify update .` (el hook post-commit lo hace
solo si está instalado).

## En un proyecto sin grafo

No lo instales por tu cuenta. Ofrécelo, y si el usuario acepta:

```bash
uv tool install "graphifyy[sql,gemini,mcp]"   # o pipx
graphify install --project && graphify hook install
graphify update .
```

Los tres extras importan: sin `[sql]` los `.sql` no aportan nada al grafo, sin
`[mcp]` el servidor falla con `ModuleNotFoundError: No module named 'mcp'`.

## Cosas que se aprenden a golpes

- **graphify se indexa a sí mismo si le dejas.** `graph.html` mete cientos de nodos
  basura. `.graphifyignore` debe excluir `graphify-out/` y, si la wiki se versiona,
  también `graphify-out/wiki/` de forma explícita: la negación de `.gitignore` le
  gana a los patrones genéricos.
- **No versiones `GRAPH_REPORT.md`.** El hook post-commit lo regenera y el clustering
  no es determinista, así que deja el árbol sucio después de cada commit.
- **Chunks grandes pierden archivos.** En `graphify extract` usa
  `--token-budget 8000`; con el valor por defecto el modelo omite documentos en
  silencio. Si avisa de archivos que "produced no nodes", repite la corrida.
- **graphify no necesita API key.** Sin `GEMINI_API_KEY` el propio agente hace la
  extracción semántica. Nunca pidas ni esperes una clave para empezar.
