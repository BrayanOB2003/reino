# Proyecto: juego de reino con cadenas de producción (nombre provisional)

## Idea central
Un juego de estrategia 2D cenital donde el poder se siente porque **cada soldado es la prueba visible de una cadena de producción que construiste**: mina → fundición → forja → equipo → soldado. Inspiración: Crusader Kings 2/3 (ascender de conde a emperador), Kingdom y Kingdom Two Crowns (empezar de cero y construir un reino defensivo).

Pilares de diseño:
- La cadena es la protagonista: si se rompe (mina perdida, falta de comida), el ejército se degrada de verdad.
- El poder se ve: peones con herramientas al inicio, guerreros equipados después.
- La progresión nunca se reinicia: se asciende de título dentro de la misma partida.
- Cada ascenso rompe el equilibrio de la cadena y obliga a mejorarla.

## Stack
- **Flutter + Flame** (decidido frente a libGDX; ver nota de riesgo abajo).
- Mapas con **Tiled** (`flame_tiled`), tiles de 64x64.
- **Simulación separada del dibujo**: la economía (recursos, producción, población, ascensos) vive en Dart puro, sin depender de Flame. Facilita pruebas, guardado y, si hace falta, moverla a un isolate.
- Estado de la economía conectado a la UI con **Riverpod o Bloc** (decidir al empezar).
- **Pathfinding A\*** sobre la cuadrícula de 64x64: usar un paquete de pub.dev o escribirlo (decidir en el hito 0).
- UI de gestión con widgets de Flutter sobre el juego.
- Animaciones a 10 fps (100 ms por fotograma), según el pack de assets.

Riesgo conocido: Flame no trae pathfinding listo ni es el mejor con cientos de unidades. Por eso el hito 0 es una prueba técnica. Si falla, replantear (libGDX o Godot).

## Assets
- Pack: **Tiny Swords (Pixel Frog)**, versión gratuita. Verificar su contenido real al descargarlo.
- Licencia: se permite uso personal y comercial y modificar. **No se permite redistribuir, revender ni reempaquetar, ni usar los assets para entrenar IA.**
  - No subir los assets a repositorios públicos (añadir la carpeta de assets a `.gitignore` si el repo es público).
  - No pasar los sprites por herramientas de IA generativa.
- El pack de enemigos es de pago; para los enemigos usar las unidades de otro color de facción del pack gratuito (rojo).
- Assets que **no existen** en el pack y hay que crear o adaptar: forja, fundición, almacén, mineral de hierro (recolorear el oro), garrote para el peón.
- Edición: Aseprite (los assets traen archivos `.aseprite`). Diferenciar niveles de equipo con tintes de color en código cuando se pueda, sin redibujar.

### Organización en el repo
- `assets/_source/`: paquetes originales **sin tocar** (Free Pack actual y la versión antigua "Update 010"). Nunca se editan; sirven para comparar y restaurar.
- `assets/images/`: copia de trabajo en snake_case, ordenada por uso: `units/<color>/<unidad>/`, `buildings/<color>/`, `resources/{wood,gold,meat,tools}/`, `terrain/`, `fx/`, `ui/`, y `legacy/` (lo de la versión antigua: mina de oro, edificios en construcción/destruidos, animación de muerte, goblins). **Aquí se edita y aquí va el arte nuevo** (forja, fundición, almacén, hierro…), en la carpeta que le toque.
- `assets/aseprite/`: los `.aseprite` editables, con la misma estructura.
- **El repo es público**: `_source/`, `images/` y `aseprite/` están en `.gitignore` por la licencia. En un clon nuevo se regeneran con `npm run assets:organize` desde el pack descargado. Las ediciones y el arte nuevo no quedan en GitHub: hay que respaldarlos aparte.
- `assets/source_map.json`: ruta de trabajo → original. Lo genera `tools/organize_assets.py` (no pisa ediciones salvo con `--force`).
- `assets/animations.json`: cómo cortar cada PNG en fotogramas (tira, cuadrícula, tamaño de fotograma, fps, nombres de filas). Lo usan el visor y lo usará el juego. Si un sprite se ve mal cortado en el visor, se arregla añadiendo una regla aquí.
- Datos verificados: fotogramas de 192×192 en peón, guerrero, arquero y monje; 320×320 en el lancero; tiles de 64; cada tileset tiene 9×6 tiles.
- Los goblins de `legacy/` **no se usan** hasta confirmar que la licencia de esa versión lo permite.

### Visor de sprites
`npm run viewer` → http://localhost:4321. Anima todo `assets/images` a 10 fps y se actualiza solo al guardar un PNG o `animations.json`. Marca cada sprite como **editado** (difiere del original, con comparación lado a lado) o **nuevo** (sin original). Detalle: fotograma a fotograma, fps, zoom, filas.

### Cómo modifica Claude los assets
Respetando la licencia, Claude **no mira ni genera** sprites con IA: no hace capturas del visor ni lee las imágenes. Solo aplica transformaciones deterministas con scripts (ImageMagick o Pillow): recolorear (oro → hierro), cambiar paletas, aplicar tintes por nivel de equipo, componer piezas existentes, recortar o reordenar fotogramas. El dibujo a mano (forja, fundición, garrote) se hace en Aseprite, y la revisión visual la hace la persona en el visor.

## MVP

### Objetivo
Una partida continua en un mapa pequeño que valide una sola sensación: "este guerrero existe porque yo construí la cadena que lo equipó". Debe notarse la diferencia entre aguantar una oleada con la cadena funcionando y sin ella.

### Entra
- **Recursos (3):** madera, mineral, carne (ovejas).
- **Edificios:** Castillo (entrega de recursos y aparición de peones), Casa (límite de población), Forja (mineral + madera → equipo), Cuartel (peón + equipo + carne → guerrero).
- **Unidades:** peón (recolecta) y guerrero (defiende).
- **Control indirecto, estilo Kingdom:** el jugador coloca edificios y decide cuántos peones van a cada recurso. Los guerreros defienden solos. No hay selección ni órdenes directas a unidades.
- **Enemigos:** oleadas periódicas desde el borde del mapa, que crecen sin fin.
- **Guardado de partida automático** (serializar el estado de la simulación a un archivo local). Es obligatorio porque la partida no se reinicia.
- **UI:** barra de recursos, menú de construcción, panel por edificio que muestre producción y **dónde se atasca la cadena**.
- Si hay tiempo: tocar un guerrero muestra su "historial" (qué forja y qué mineral lo equiparon).

### Ascenso (en lugar de victoria)
- No hay pantalla de victoria ni reinicio. Cada 5 oleadas queda **disponible** un ascenso de título; el jugador elige cuándo ascender, pero las oleadas siguen creciendo.
- El MVP incluye **un solo ascenso: conde → duque**.
- Antes de ascender se muestra una pantalla de aviso: "al ascender necesitarás X, Y y Z".
- El ascenso desbloquea un segundo nivel de equipo y una zona nueva del mapa, pero sube las exigencias para forzar la mejora de la cadena:
  - **Recolección:** el yacimiento inicial es finito y se agota; la zona nueva tiene más mineral pero lejos del castillo, así que hace falta un **almacén** cerca y más peones.
  - **Reclutamiento:** el guerrero de nivel 2 exige **acero**, que sale de una **fundición** nueva (mineral + madera → lingote; forja: lingote → armadura). La cadena pasa de dos a tres pasos.
  - **Comida:** los soldados consumen carne de forma continua (flujo, no gasto único).
- Recorte posible si el alcance es demasiado: dejar fuera las herramientas mejoradas que aceleran la recolección (la forja haría herramientas además de armas).

### Derrota
Propuesta (por confirmar): **derrota blanda**. El castillo no se destruye, pero si los enemigos llegan a él saquean parte de los recursos, matan peones y dañan edificios. Duele y obliga a reconstruir, pero no borra el progreso. Alternativa descartada por ahora: game over que devuelve al último guardado.

### Queda fuera del MVP (v2)
Más títulos (rey, emperador), vasallos, conquista, varios asentamientos, caravanas, más tiers de armadura, audio, tecnologías, multijugador.

## Hitos
0. **Prueba técnica:** mapa de Tiled con 100 peones caminando con A\* en Flame. Medir fluidez en el móvil de pruebas. Decide si Flame sigue.
1. **Recolección:** el peón va al árbol, tala y entrega en el castillo; contador en pantalla.
2. **Construcción:** colocar casa, forja y cuartel en el mapa.
3. **La cadena:** la forja consume mineral y madera; el cuartel saca guerreros equipados. **Aquí entra el guardado de partida.**
4. **Oleadas continuas y combate:** enemigos que llegan, guerreros que defienden, derrota blanda, y el primer ascenso con las tres presiones.
5. **Pulido:** historial del guerrero, retroalimentación visual, pantallas de aviso y de ascenso.

## Riesgos
- **Curva de dificultad** con oleadas infinitas: empezar con una fórmula simple de crecimiento y ajustarla jugando.
- **Contenido tras el ascenso:** por eso el MVP se queda en un solo ascenso y se valida si engancha antes de sumar más.
- **Dificultad percibida como castigo:** mitigar con el aviso previo al ascenso y el panel que muestra el cuello de botella.

## Decisiones pendientes
- Derrota blanda vs game over con último guardado (se asume blanda hasta confirmar).
- Riverpod vs Bloc.
- Paquete de pathfinding de pub.dev vs A\* propio.
- Nombre del proyecto.

## Convenciones para Claude Code
- Mantener la simulación en Dart puro y testeable; Flame solo dibuja y captura entrada.
- Preguntar antes de decidir lo que aparece en "Decisiones pendientes".
- Empezar siempre por el hito 0 antes de construir el resto.
