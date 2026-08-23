# grapify — kit de integración de graphify

Configuración reutilizable para instalar [graphify](https://pypi.org/project/graphifyy/)
como **gestor de documentación** en cualquier proyecto, sin tener que redescubrir
cada vez qué falla.

No es un fork de graphify: es el pegamento (reglas, hooks, comando `/docs`,
plantillas de configuración) más las lecciones aprendidas instalándolo de verdad.

## Instalación en un proyecto nuevo

```bash
uv tool install "graphifyy[sql,gemini,mcp]"    # o: pipx install "graphifyy[sql,gemini,mcp]"
graphify install --project
graphify hook install
graphify update .
```

Los tres extras importan:

| Extra | Sin él |
|---|---|
| `sql` | Los `.sql` no aportan nada al grafo (`tree_sitter_sql not installed`) |
| `gemini` | No hay backend para extracción semántica ni nombrado de comunidades |
| `mcp` | El servidor falla con `ModuleNotFoundError: No module named 'mcp'` |

Luego copia las plantillas de `plantillas/` al proyecto y el comando de
`claude/commands/` a su `.claude/commands/`. Ver [INSTALACION.md](INSTALACION.md).

## Qué hay aquí

| Ruta | Qué es |
|---|---|
| `claude/CLAUDE.md` | Setup **global** de Claude (`~/.claude/CLAUDE.md`): graphify como gestor de documentación por defecto en todos los proyectos |
| `claude/commands/docs.md` | Comando `/docs`: reindexa, verifica omisiones, renombra comunidades y regenera la wiki |
| `plantillas/.graphifyignore` | Evita que graphify se indexe a sí mismo |
| `plantillas/.mcp.json` | Registra el servidor MCP del grafo |
| `plantillas/settings.json` | Hooks `PreToolUse` que consultan el grafo antes de leer en crudo |
| `plantillas/CLAUDE.md` | Sección de proyecto: orden de consulta y mantenimiento |
| `LECCIONES.md` | Los errores reales y cómo se arreglan |

## Lo importante en una línea

**graphify no necesita API key.** Sin `GEMINI_API_KEY` el propio agente hace la
extracción semántica. La clave solo lo hace más rápido y sin gastar contexto.
