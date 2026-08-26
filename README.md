# grapify — kit de integración de graphify

Sigue el flujo oficial de [Graphify-Labs/graphify](https://github.com/Graphify-Labs/graphify)
y le añade lo que su README no cubre pero aparece al instalarlo de verdad.

No es un fork: es el pegamento (plantillas, instalador, comando `/docs`) más las
lecciones de haberlo integrado en un proyecto real.

## Instalación — el flujo oficial

Tal y como lo documenta el README de graphify:

```bash
pip install graphifyy && graphify install
```

> **Windows: instala Python primero.** No viene con el sistema, así que `pip` y `py`
> no existen y el comando de arriba falla antes de empezar. Ver el
> [paso 0 de INSTALACION.md](INSTALACION.md#0-python-windows).

Y luego, dentro de Claude Code, en el directorio del proyecto:

```
/graphify .
```

Eso es todo lo que hace falta para tener un grafo. El resto de este repositorio
es para lo que viene después.

> **Windows.** Si `graphify` no se reconoce, añade la carpeta Scripts de Python al
> PATH (`%APPDATA%\Python\Python3xx\Scripts`) o usa `pipx install graphifyy`, que
> lo resuelve solo.
> **macOS.** Si `pip install` falla con `externally-managed-environment`, usa
> `pipx install graphifyy`.

## Comandos del skill

Los que trae graphify, para tenerlos a mano:

```
/graphify .                  # construir el grafo del directorio actual
/graphify . --update         # re-extraer solo lo que cambio
/graphify . --wiki           # wiki navegable: index.md + un articulo por comunidad
/graphify . --watch          # sincronizar el grafo segun cambian los archivos
/graphify . --mode deep      # extraccion agresiva de aristas INFERRED
/graphify query "<pregunta>"
/graphify path "A" "B"
/graphify explain "<concepto>"

graphify hook install        # hook post-commit: reconstruye el grafo en cada commit
```

## Lo que este kit añade

El README oficial no menciona nada de esto, y las cuatro cosas dan problemas reales:

| Añadido | Por qué |
|---|---|
| `pip install "graphifyy[sql,gemini,mcp]"` | Sin `[sql]` los `.sql` no entran al grafo; sin `[mcp]` el servidor MCP **instala bien pero falla al ejecutarse**; `[gemini]` habilita el backend rápido |
| `plantillas/.graphifyignore` | Sin él graphify **se indexa a sí mismo**: `graph.html` metió ~400 nodos basura en un proyecto medido |
| `--token-budget 8000` | Con el valor por defecto el modelo **omite archivos en silencio**: 38 de 51 documentos en una corrida |
| `plantillas/.mcp.json` | Registra el grafo como servidor MCP del proyecto, para consultarlo desde Claude Code sin salir al CLI |

Todo está en **[LECCIONES.md](LECCIONES.md)** con síntoma, causa y arreglo.

## Contenido

| Ruta | Qué es |
|---|---|
| `instalar.sh` / `instalar.ps1` | Instalador de un comando: aplica el flujo oficial más los cuatro añadidos y **verifica** el resultado |
| `INSTALACION.md` | Paso a paso manual, por si prefieres no usar el script |
| `LECCIONES.md` | Los 8 problemas reales encontrados, con su arreglo |
| `claude/CLAUDE.md` | Setup global (`~/.claude/CLAUDE.md`): graphify como gestor de documentación por defecto |
| `claude/commands/docs.md` | Comando `/docs`: reindexa, verifica omisiones y regenera la wiki |
| `plantillas/` | `.graphifyignore`, `.mcp.json`, `settings.json` y la sección de `CLAUDE.md` |

## Utilidades

`utilidades/respaldar-proyectos.ps1` — escanea proyectos locales en busca de
credenciales y, si están limpios, los sube a repos privados de GitHub. No es parte
de graphify; vive aquí porque este es el repositorio de herramientas.

```powershell
irm https://raw.githubusercontent.com/solisparraalan-collab/grapify/main/utilidades/respaldar-proyectos.ps1 -OutFile respaldar-proyectos.ps1
powershell -ExecutionPolicy Bypass -File .\respaldar-proyectos.ps1          # escanear
powershell -ExecutionPolicy Bypass -File .\respaldar-proyectos.ps1 -Subir   # crear repos privados y subir
```

## Uso del instalador

```bash
./instalar.sh /ruta/al/proyecto            # Linux, macOS
```

```powershell
.\instalar.ps1 C:\ruta\al\proyecto         # Windows
```

Con `GEMINI_API_KEY` en el entorno indexa también documentos e imágenes sin gastar
contexto de la sesión. **Sin ella funciona igual**: graphify no necesita API key —
el propio agente hace la extracción semántica cuando corres `/graphify .`.
