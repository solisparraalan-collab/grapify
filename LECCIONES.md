# Lecciones instalando graphify

> Nada de esto está en el [README oficial](https://github.com/Graphify-Labs/graphify).
> Por eso existe este archivo.

Errores reales encontrados integrándolo en un proyecto de verdad, con el síntoma,
la causa y el arreglo. Todos costaron tiempo la primera vez.

---

## 1. graphify se indexa a sí mismo

**Síntoma.** El grafo tiene cientos de nodos más de los que debería y aparecen
símbolos que no reconoces.

**Causa.** `graphify-out/graph.html` es ~1 MB de JavaScript generado. Si no está
excluido, el extractor AST lo trata como código fuente. En un proyecto medido esto
metió **~400 nodos basura**: el grafo pasaba de 1359 nodos inflados a ~1060 reales.

**Arreglo.** `.graphifyignore`. Y tiene que ser más amplio de lo que parece: no
basta con `.claude/skills/`. Medido en un proyecto de prueba de 4 archivos, con
solo esa regla el grafo salía con **4 comunidades, de las cuales 2 eran sobre
graphify** (`Graphify_Project`, `Graphify_Project_Tools`). Las fuentes del ruido:

| Ruta | Por qué ensucia |
|---|---|
| `.claude/` completo | El skill, el comando `/docs` y `.claude/CLAUDE.md` hablan de graphify |
| `.mcp.json` | Configuración pura; aportaba 3 nodos |
| `CLAUDE.md` de la raíz | `graphify install --project` escribe ahí su propia sección. Recién instalado ese archivo es 100% texto sobre graphify |
| `graphify-out/` | `graph.html` y la caché |

Con las cuatro excluidas, el mismo proyecto pasó a **3 comunidades, todas suyas**:
`Order and User Management`, `IVA 16%`, `esquema.sql`.

Si tu `CLAUDE.md` lleva reglas de negocio que sí quieres en el grafo, quita esa
línea del `.graphifyignore` y asume el ruido de la sección de graphify.

**Y hay una segunda vía, más sutil.** Si versionas la wiki, tu `.gitignore` lleva
una negación:

```gitignore
/graphify-out/*
!/graphify-out/wiki/
```

Esa negación **le gana** al patrón genérico `graphify-out/` de `.graphifyignore`, y
el hook post-commit reindexa los artículos de la wiki como corpus. Efecto: las
comunidades se reagrupan y pierden sus nombres semánticos. Hay que excluir la wiki
de forma explícita:

```gitignore
graphify-out/
graphify-out/**
graphify-out/wiki/
graphify-out/wiki/**
graphify-out/GRAPH_REPORT.md
```

**Cómo verificarlo.** Debe dar 0:

```bash
python3 -c "import json;g=json.load(open('graphify-out/graph.json'));print(len([x for x in g['nodes'] if 'graphify-out' in (x.get('source_file') or '')]))"
```

---

## 2. No versiones GRAPH_REPORT.md

**Síntoma.** Después de cada commit el árbol queda sucio con `GRAPH_REPORT.md`
modificado, para siempre.

**Causa.** El hook post-commit reconstruye el grafo, y el clustering no es
determinista: dos corridas seguidas sobre el mismo código dan 1089 y 1087 nodos.
El reporte cambia solo.

**Arreglo.** Versiona únicamente `graphify-out/wiki/`, que solo cambia cuando corres
`graphify export wiki` a propósito.

---

## 3. Los chunks grandes pierden archivos en silencio

**Síntoma.** Documentos que sabes que existen no aparecen en el grafo. El aviso es
fácil de pasar por alto:

```
WARNING: 38/51 dispatched file(s) produced no nodes and are absent from the graph
```

**Causa.** `graphify extract` agrupa archivos en chunks según `--token-budget`
(60000 por defecto). Con chunks grandes el modelo devuelve una respuesta válida
pero **omite archivos**. Con 51 archivos en 2 chunks se perdieron 38.

**Arreglo.** `--token-budget 8000`. Con eso los mismos archivos entraron completos.
Si el aviso aparece, repite la corrida: la extracción incremental reintenta solo
los que faltan y respeta la caché.

---

## 4. Los extras del paquete no son opcionales

```bash
uv tool install "graphifyy[sql,gemini,mcp]"
```

| Falta | Qué rompe |
|---|---|
| `sql` | `tree_sitter_sql not installed` — los `.sql` no aportan nada al grafo |
| `gemini` | Sin backend para extracción semántica ni nombrado de comunidades |
| `mcp` | `ModuleNotFoundError: No module named 'mcp'` al arrancar el servidor |

El `graphify-mcp` se instala igual con `uv tool install graphifyy`, pero **falla al
ejecutarse**. El error solo aparece al hacer el handshake, no al instalar.

---

## 5. graphify NO necesita API key

Es lo primero que uno asume mal. Del propio `SKILL.md`:

> graphify needs no API key. Never ask the user for one, and never block on one.

El código se extrae por AST, sin LLM. Solo la parte semántica (documentos, papers,
imágenes) usa un modelo, y sin `GEMINI_API_KEY` **el agente anfitrión hace ese
trabajo**. La clave solo lo hace más rápido y sin gastar contexto de la sesión.

Referencia de coste: un proyecto de ~250 archivos costó **~$0.11** en Gemini,
incluyendo tres reindexaciones completas y dos rondas de nombrado de comunidades.

---

## 6. Los hooks se instalan con ruta absoluta

**Síntoma.** `.claude/settings.json` queda con algo así:

```json
"command": "/home/tu-usuario/.local/bin/graphify hook-guard search"
```

Esa ruta solo existe en la máquina donde instalaste. Si versionas el archivo, en
otro equipo el hook apunta a un binario inexistente.

**Arreglo.** Déjalo como `graphify hook-guard search` y asegúrate de que esté en el
`PATH` (`uv tool install` y `pipx` lo dejan en `~/.local/bin`).

---

## 7. Consulta en el idioma del código

Si los símbolos están en español (`obtenerUsuario`, `calcularTotal`), una pregunta
en inglés devuelve `No matching nodes found`. No es que el grafo esté
mal: la búsqueda parte de coincidencias con los nombres de los nodos.

---

## 8. El rebuild del hook degrada los nombres de comunidad

**Síntoma.** Después de unos commits, comunidades que se llamaban
`Auth and Session Management` vuelven a llamarse `hub/page.tsx`.

**Causa.** El hook post-commit corre `graphify update`, que es AST puro y reagrupa
comunidades. Las nuevas no tienen etiqueta guardada y caen al nombre de su hub.

**Arreglo.** Cuando importe, refresca:

```bash
GEMINI_API_KEY=… graphify label . --backend gemini && graphify export wiki
```

---

## 9. En Windows el muro es Python, no graphify

**Síntoma.** Antes siquiera de instalar graphify:

```
pip : El término 'pip' no se reconoce como nombre de un cmdlet...
py  : El término 'py' no se reconoce como nombre de un cmdlet...
```

**Causa.** Windows no trae Python. El README oficial de graphify empieza por
`pip install graphifyy` dando por hecho que existe. En macOS y Linux casi siempre
sí; en Windows casi nunca.

Que fallen **los dos**, `pip` y `py`, es el diagnóstico: si solo fallara `pip`,
Python estaría instalado y sería un problema de PATH.

**Arreglo.**

```powershell
winget install --id Python.Python.3.13 -e
# cerrar y reabrir PowerShell
python -m pip install --user pipx
python -m pipx ensurepath
# cerrar y reabrir PowerShell
pipx install "graphifyy[sql,gemini,mcp]"
```

Tres reinicios de terminal porque cada paso escribe en el PATH y PowerShell solo lo
lee al arrancar.

**Por qué `pipx` y no `pip`.** Con `pip install --user`, `graphify.exe` acaba en
`%APPDATA%\Python\Python3xx\Scripts`, que no está en el PATH por defecto: te
topas con el mismo error, ahora con `graphify`. `pipx ensurepath` lo arregla. Es el
mismo muro dos veces, y el README oficial solo avisa del segundo.

