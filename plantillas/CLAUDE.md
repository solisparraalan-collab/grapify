<!--
  Plantilla: seccion de graphify para el CLAUDE.md de un proyecto.
  Pega esto en el CLAUDE.md de la raiz del proyecto y ajusta las rutas de docs.
-->

## graphify — gestor principal de documentación

graphify es el gestor de documentación de este proyecto. El grafo de conocimiento
(`graphify-out/`) indexa el código, los `.sql`, los documentos y las imágenes. La
wiki generada es el mapa canónico: `graphify-out/wiki/index.md`, con un artículo
por comunidad del grafo.

Se consulta por tres canales, equivalentes en contenido:

| Canal | Cuándo |
|---|---|
| MCP (`.mcp.json`) | Dentro de Claude Code: `query_graph`, `god_nodes`, `shortest_path`, `get_community`. Es el más directo. |
| CLI | Fuera de Claude o en scripts: `graphify query`, `path`, `explain`, `affected`. |
| Wiki | Navegación humana y lectura amplia: `graphify-out/wiki/index.md`. |

### Orden de consulta

Antes de leer archivos en crudo, en este orden:

1. **`query_graph` / `graphify query "<pregunta>"`** — devuelve un subgrafo acotado.
   Para relaciones entre dos cosas, `shortest_path` / `graphify path "A" "B"`.
   Para un concepto concreto, `graphify explain "<X>"`.
2. **`graphify-out/wiki/index.md`** → el artículo de la comunidad que corresponda.
3. **`graphify-out/GRAPH_REPORT.md`** — solo para revisión de arquitectura amplia.
4. **Los archivos fuente**, ya orientado por los pasos anteriores.

Consulta en el idioma en que está escrito el código: si los símbolos están en
español, una pregunta en inglés no encuentra nodos.

### Escribir y mantener documentación

- Los documentos viven donde ya viven. **La wiki no se edita a mano** — es salida
  generada.
- Después de añadir o cambiar un documento, corre `/docs` para reindexarlo. Sin eso
  el documento existe pero el grafo no lo conoce.
- Después de modificar código, `graphify update .` (AST, sin coste de API). El hook
  post-commit ya lo hace solo.
- No dupliques en un README lo que el grafo describe mejor: enlaza al artículo de
  la wiki.

### .gitignore

```gitignore
# graphify: solo se versiona la wiki (legible, estable, util en PRs).
# GRAPH_REPORT.md queda fuera a proposito: el hook post-commit lo regenera en
# cada commit y dejaria el arbol sucio permanentemente.
/graphify-out/*
!/graphify-out/wiki/
```
