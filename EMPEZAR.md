# Para empezar

*El último rastro* es un juego de cartas y de rol en la jungla. Con esta guía lo bajás, lo probás y lo cambiás, sin haber usado git antes.

## Instalar (una sola vez)

1. **Godot 4.7.2**, la versión **estándar** (no la que dice .NET), desde godotengine.org. No se instala: se descomprime y se abre.
2. **GitHub Desktop**, desde desktop.github.com. Entrá con tu cuenta de GitHub y aceptá la invitación al proyecto, que llega por correo.
3. **Claude Code**, desde claude.com/claude-code.
4. En GitHub Desktop: **File > Clone repository**, elegí `el-ultimo-rastro` y dónde guardarlo.
5. En Godot: **Importar** y elegí el `project.godot` de esa carpeta. La primera vez tarda, porque prepara los dibujos.
6. **F5** para jugar.

Se camina con WASD o flechas. E (mantener) junta o se acerca, C (mantener) acampa, I abre la mochila y N empieza en otro mapa.

## Cada día

Una **rama** es tu copia de trabajo: lo que hacés ahí no toca el juego de los demás hasta que lo juntás. Todo esto es en GitHub Desktop.

1. **Traer lo nuevo:** parate en la rama `main` y tocá **Fetch origin** y **Pull origin**.
2. **Abrir tu rama:** **Branch > New branch**, con un nombre corto, por ejemplo `historia-del-comienzo`.
3. **Trabajar y probar:** cambiá algo y jugalo con F5. Pedile a Claude que corra las pruebas.
4. **Guardar:** escribí en una línea qué cambiaste y tocá **Commit**. Guardá seguido, en partes chicas.
5. **Subir:** **Publish branch** la primera vez, **Push origin** las siguientes.
6. **Juntar**, cuando funciona: **Branch > Create pull request**, y en la página que se abre, **Create** y **Merge**. Después volvé al paso 1.

**Si aparece un conflicto**, los dos cambiaron lo mismo. No elijas al azar: tocá **Abort merge**, que deja todo como estaba, y hablen de cuál
queda. Claude puede explicarte qué cambió cada uno.

## Quién toca qué

| Quién | Qué | Dónde |
|---|---|---|
| Rocío | Mecánicas, historias, textos, cartas, lugares y números | `definitions/`, `models/` y `use_cases/` de cada módulo, `MECANICAS.md` y `DECISIONES.md` |
| Gabriel | Dibujos y animaciones | `view/` de cada módulo, `shared/view/` y `comfy/` |

**Avísense antes** de sumar un animal o una tribu, que necesitan las dos partes, y de tocar una escena (`.tscn`) que use el otro: son
difíciles de juntar.

## Con Claude

Abrí la carpeta del proyecto en Claude Code. Las reglas y las mecánicas las lee solo. Pedile las cosas como a una persona:

- "Explicame cómo funciona la confianza de las tribus."
- "Quiero una historia nueva: una mujer busca a su hija. Proponeme los pasos antes de hacerla."
- "El jaguar me parece muy difícil. ¿Qué números cambiarías?"

La primera vez, decile en qué carpeta dejaste Godot: lo necesita para correr las pruebas.

## Por dónde seguir

1. **Jugar** un rato y anotar lo que no se entiende o aburre.
2. **Leer** [MECANICAS.md](MECANICAS.md), qué hace cada cosa, y [DECISIONES.md](DECISIONES.md), qué ya se decidió y qué falta.
3. **La historia:** el comienzo, la última zona y el final. Hay una sola historia hecha, "El hermano de Yara", como ejemplo:
   `modules/stories/definitions/yaras_brother.tres`.
4. **Guardar la partida.** Todavía no se puede.
5. Más cartas, lugares e historias. Eso se hace llenando fichas, sin programar.
