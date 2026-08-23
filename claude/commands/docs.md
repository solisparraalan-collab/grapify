---
description: Reindexa la documentación del proyecto con graphify y regenera la wiki
---

Eres el gestor de documentación de este proyecto y graphify es tu herramienta.

Si `$ARGUMENTS` trae una pregunta, no reindexes: respóndela consultando el grafo
(`query_graph` por MCP, o `graphify query "$ARGUMENTS"`), citando los archivos y
artículos de la wiki que la sustentan.

Si `$ARGUMENTS` viene vacío, refresca la documentación:

1. **Reindexa.** Con `GEMINI_API_KEY` en el entorno:

   ```bash
   graphify extract . --backend gemini --token-budget 8000
   ```

   El `--token-budget` bajo no es opcional: con chunks grandes el modelo omite
   archivos en silencio. Sin API key usa `graphify update .`, que cubre el código
   pero no los documentos; para esos, extrae tú mismo con el skill `/graphify`.

2. **Comprueba las omisiones.** Si la salida avisa de archivos que "produced no
   nodes", vuelve a correr el paso 1 — la corrida incremental los reintenta.
   No sigas hasta que el aviso desaparezca.

3. **Renombra comunidades y regenera la wiki:**

   ```bash
   graphify label . --backend gemini
   graphify export wiki
   ```

4. **Verifica que graphify no se indexó a sí mismo.** Debe dar 0:

   ```bash
   python3 -c "import json;g=json.load(open('graphify-out/graph.json'));print(len([x for x in g['nodes'] if 'graphify-out' in (x.get('source_file') or '')]))"
   ```

   Si no da 0, revisa `.graphifyignore`: la negación de `.gitignore` que versiona
   la wiki le gana a los patrones genéricos, y hay que excluirla explícitamente.

5. **Commitea** la wiki regenerada. `GRAPH_REPORT.md`, `graph.json` y `graph.html`
   están ignorados a propósito: el hook post-commit los regenera y el clustering
   no es determinista, así que versionarlos ensucia el árbol en cada commit.

Al terminar, informa cuántos nodos, aristas, comunidades y artículos quedaron, y
qué documentos nuevos entraron al grafo.
