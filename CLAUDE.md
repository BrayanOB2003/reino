# Proyecto: juego de reino con cadenas de producción (nombre provisional)

## Idea central
Un juego de estrategia 2D cenital donde el poder se siente porque **cada soldado es la prueba visible de una cadena de producción que construiste**: mina → fundición → forja → equipo → soldado. Inspiración: Crusader Kings 2/3 (ascender de conde a emperador), Kingdom y Kingdom Two Crowns (empezar de cero y construir un reino defensivo), Northgard (territorios y oficios), The Settlers (cadenas con transporte).

Pilares de diseño:
- La cadena es la protagonista: si se rompe (mina perdida, falta de comida), el ejército se degrada de verdad.
- El poder se ve: peones con herramientas al inicio, guerreros equipados después, lanceros al final.
- La progresión nunca se reinicia: se asciende de título dentro de la misma partida.
- Cada ascenso rompe el equilibrio de la cadena y obliga a mejorarla.

## Stack
- **Flutter + Flame** (decidido frente a libGDX; ver nota de riesgo abajo).
- Mapas con **Tiled** (`flame_tiled`), tiles de 64x64.
- **Simulación separada del dibujo**: la economía (recursos, producción, transporte, población, ascensos) vive en Dart puro, sin depender de Flame. Facilita pruebas, guardado y, si hace falta, moverla a un isolate.
- Simulación por **ticks fijos** (10 por segundo), determinista.
- Todos los números de equilibrio en un **`balance.json`**, nunca fijos en el código.
- Estado de la economía conectado a la UI con **Riverpod** (`flutter_riverpod`, decidido en la fase 2): el juego publica un `RealmSummary` inmutable en `summaryProvider` y la interfaz manda órdenes (`Command`) a la simulación con `Realm.issue`.
- **Pathfinding A\* propio** (`packages/simulation/lib/src/pathfinding/`): 8 direcciones sin cortar esquinas, heurística octil, memoria reutilizada entre búsquedas y suavizado por línea de visión. Se eligió frente a pub.dev porque los paquetes revisados (`astar_dart`, `a_star`, `gridfind`) tenían muy poco uso (≤ 4 likes) y `astar_dart` solo está marcado para Flutter, no para Dart puro.
- UI de gestión con widgets de Flutter sobre el juego.
- Animaciones a 10 fps (100 ms por fotograma), según el pack de assets.

Riesgo conocido: Flame no trae pathfinding listo ni es el mejor con cientos de unidades, y el transporte de recursos multiplica las unidades caminando. Por eso el hito 0 es una prueba técnica. Si falla, replantear (libGDX o Godot).

## Estructura del repositorio (monorepo)
Workspace de Dart (`pubspec.yaml` en la raíz con `workspace:`):
- `apps/game/`: la app Flutter + Flame. Solo dibuja y captura entrada. Sus imágenes salen de `apps/game/assets/images`, que es un **enlace simbólico** a `assets/images` de la raíz.
- `packages/simulation/`: la simulación en Dart puro (sin Flutter ni Flame), con sus tests. Cada carpeta de `lib/src/` es un módulo (`core/`, `resources/`, `population/`, `jobs/`…), y sus tests van en la carpeta equivalente de `test/`.
- `docs/plan.md`: módulos y fases del proyecto.
- `assets/`: los sprites (ver "Assets").
- `tools/`: visor de sprites y scripts de assets (Node y Python).

Comandos (desde la raíz):
- `flutter pub get`: instala las dependencias de todo el workspace.
- `cd packages/simulation && dart test`: tests de la simulación.
- `cd apps/game && flutter test` / `flutter analyze` / `flutter run -d chrome` (o `-d macos`, o el móvil conectado).
- Prueba de rendimiento en el móvil: `cd apps/game && flutter run -t lib/main_benchmark.dart --release --dart-define=PAWNS=100`.
- Rendimiento de la simulación sin gráficos: `cd packages/simulation && dart run tool/benchmark.dart 100 120`.
- Al usar sprites de carpetas nuevas hay que añadir cada carpeta a `flutter: assets:` en `apps/game/pubspec.yaml` (Flutter no incluye subcarpetas solas).

Estado actual del código (fases 0, 1 y 2):
- Mapa de prueba de Tiled `apps/game/assets/tiles/test_island.tmx`, generado con `python3 -I tools/maps/generate_test_map.py` y editable en Tiled (`assets/tiles/terrain` enlaza al tileset). Convenciones: capa `ground` (hierba transitable, vacío = agua), capa de objetos `entities` (`name` = castle/tree/gold/sheep/rock) y rectángulo `pasture` en la capa `zones`.
- Simulación: mapa y celdas, A\*, recolección (leñador, minero, pastor), naturaleza (árboles que rebrotan, oro finito, ovejas que pastan y se reproducen), población (nacen peones con carne si hay hueco), reparto de oficios con objetivos por oficio, construcción de casas por los peones sin oficio, órdenes del jugador (`SetJobTarget`, `PlaceBuilding`) y recálculo de caminos cuando cambia el mapa.
- Juego: partida nueva según `balance.json` (3 peones, 20 madera, 6 carne). Barra de recursos y población, panel de oficios con +/−, menú de construcción con vista previa que sigue el centro de la pantalla, obras con barra de progreso, cámara con arrastrar, pellizcar y rueda del ratón.
- Prueba de rendimiento: `lib/main_benchmark.dart` y `packages/simulation/tool/benchmark.dart`.
- En web (solo depuración), `?focus=x,y&tiles=n` en la URL acerca la cámara a la celda (x, y).
- Para probar la build web: `node tools/serve_web.mjs apps/game/build/web 4402` (sin caché).
- `apps/game/test/game_screen_test.dart` carga el juego real y usa la interfaz (pulsar +, colocar una casa, esperar a que se construya).

## Assets
- Pack: **Tiny Swords (Pixel Frog)**, versión gratuita (y la versión antigua "Update 010").
- Licencia: se permite uso personal y comercial y modificar. **No se permite redistribuir, revender ni reempaquetar, ni usar los assets para entrenar IA.**
  - No subir los assets a repositorios públicos (añadir la carpeta de assets a `.gitignore` si el repo es público).
- **Decisión: no se crea arte nuevo para el MVP.** Se usa solo lo que trae el pack (ver "Assets del MVP"). El arte propio o encargado queda para cuando el MVP demuestre que el juego engancha (primera opción: preguntar a Pixel Frog).
- El experimento del peón con garrote (`tools/edits/club.py`, `units/blue/pawn/*_club.png`) se abandonó; sus archivos quedan solo como referencia.
- Los sprites miran a la derecha y se voltean para la izquierda. No hay animaciones hacia arriba o abajo (salvo los ataques del lancero en 5 direcciones). El movimiento es libre en 2D; el combate y el trabajo se hacen **colocándose a un lado del objetivo**.

### Organización en el repo
- `assets/_source/`: paquetes originales **sin tocar**. Nunca se editan; sirven para comparar y restaurar.
- `assets/images/`: copia de trabajo en snake_case, ordenada por uso: `units/<color>/<unidad>/`, `buildings/<color>/`, `resources/{wood,gold,meat,tools}/`, `terrain/`, `fx/`, `ui/`, y `legacy/` (lo de la versión antigua: mina de oro, edificios en construcción/destruidos, animación de muerte, goblins).
- `assets/aseprite/`: los `.aseprite` editables, con la misma estructura.
- **El repo es público**: `_source/`, `images/` y `aseprite/` están en `.gitignore` por la licencia. En un clon nuevo se regeneran con `npm run assets:organize` desde el pack descargado.
- `assets/source_map.json`: ruta de trabajo → original. Lo genera `tools/organize_assets.py` (no pisa ediciones salvo con `--force`).
- `assets/derived_map.json`: sprite generado → sprite del que sale (para comparar en el visor).
- `assets/animations.json`: cómo cortar cada PNG en fotogramas (tira, cuadrícula, tamaño de fotograma, fps, nombres de filas). Lo usan el visor y el juego.
- Datos verificados: fotogramas de 192×192 en peón, guerrero, arquero y monje; 320×320 en el lancero; tiles de 64; cada tileset tiene 9×6 tiles.

### Visor de sprites
`npm run viewer` → http://localhost:4321. Anima todo `assets/images` a 10 fps y se actualiza solo al guardar un PNG o `animations.json`. Marca cada sprite como **editado** (con comparación lado a lado con el original) o **nuevo** (con comparación con el sprite del que sale, si se conoce).

### Ediciones de sprites por script
- Viven en `tools/edits/`, con sus parámetros arriba de cada archivo.
- **Todo lo que no sea el cambio pedido queda idéntico al original.** Cada script comprueba píxel a píxel que fuera de la zona editada no cambió nada, y falla si no es así.
- Se prueban **solo en azul**; los demás colores se generan cuando la persona aprueba el resultado.
- Adecuadas para trabajo mecánico (recolores, tintes, paletas, variantes por color). No para dibujar formas nuevas.

## MVP

### Objetivo
Una partida continua que valide una sola sensación: "este guerrero existe porque yo construí la cadena que lo equipó". Debe notarse la diferencia entre aguantar una oleada con la cadena funcionando y sin ella.

### Mapa y territorios
- **Un único mapa de Tiled** dividido en **5 territorios** (el del jugador y 4 vecinos), separados por ríos, bosques o caminos. Sin pantalla de mapa mundial aparte.
- **Al empezar, el jugador elige su territorio entre 3**, cada uno con un carácter: bosque (mucha madera, fácil de defender), montaña (mucho oro, poca carne, expuesto), pradera (muchas ovejas, poca madera, abierto).
- Los territorios que no son del jugador están ocupados por enemigos (rojos), cada uno con un campamento o castillo rojo.

### Recursos
| Recurso | Fuente | Comportamiento |
|---|---|---|
| **Madera** | Árboles (~20 cada uno, luego tocón) | Se renueva: el tocón vuelve a ser árbol con el tiempo |
| **Oro** (hace de "mineral") | Piedras de oro y mina | **Finito**: es la presión principal, obliga a expandirse |
| **Carne** | Ovejas (~4 cada una) | Se renueva si quedan al menos 2 ovejas (nacen nuevas) |

Productos intermedios: **equipo** (nivel 1); tras ascender, **lingote** y **armadura**.

### Peones y población
- **Nacen solos en el castillo**: uno cada cierto tiempo, mientras haya hueco de población y carne en el almacén (cada peón cuesta carne).
- **Las casas suben el límite de población.** Los soldados también cuentan para la población.
- Se empieza con 3 peones y algo de carne. Si no queda ningún peón, el castillo genera uno gratis para que la partida nunca se atasque.

### Oficios (control indirecto)
El jugador reparte peones entre oficios con botones +/−. No hay selección ni órdenes directas a unidades.
| Oficio | Animación | Qué hace |
|---|---|---|
| Leñador | `interact_axe`, `run_wood` | Madera → punto de entrega más cercano |
| Minero | `interact_pickaxe`, `run_gold` | Oro → punto de entrega más cercano |
| Pastor | `interact_knife`, `run_meat` | Carne → punto de entrega más cercano |
| **Porteador** | `run_wood` / `run_gold` / `run_meat` | Mueve recursos entre almacenes y edificios de producción |
| **Herrero** | `interact_hammer` | Trabaja en la forja (sin herrero no produce) |
| *Duque:* **Fundidor** | `interact_hammer` | Trabaja en la fundición |
| Desocupados | `idle` | Construyen edificios automáticamente |

### Logística y transporte
- Los recolectores cargan unas pocas unidades por viaje y las entregan en el **punto de entrega más cercano** (castillo o almacén). La distancia importa: un almacén cerca de un recurso lejano multiplica la producción.
- **Cada edificio de producción tiene un pequeño inventario** de entrada y de salida.
- Los **porteadores** llevan insumos del almacén a los edificios (oro y madera a la forja) y productos entre edificios (equipo de la forja al cuartel). Se reparten solos, atendiendo primero al edificio que más tiempo lleva esperando; el jugador solo decide **cuántos** hay. Sin carreteras ni prioridades manuales en el MVP.

### Edificios y recetas (números iniciales, a ajustar en `balance.json`)
| Edificio | Asset | Coste | Receta | Necesita |
|---|---|---|---|---|
| **Castillo** | `castle` | — | 2 carne → 1 peón (20 s) | Hueco de población |
| **Casa** | `house_1–3` | 10 madera | +4 de población | — |
| **Forja** | `archery` + fuego de `fx/` mientras produce | 15 madera + 5 oro | 2 oro + 1 madera → 1 equipo (20 s) | 1 herrero |
| **Cuartel** | `barracks` | 20 madera | 1 peón + 1 equipo + 2 carne → 1 guerrero (10 s) | — |
| *Duque:* **Almacén** | `house_3` o `tower` | 15 madera | Punto de entrega | — |
| *Duque:* **Fundición** | `monastery` + fuego | 20 madera + 10 oro | 2 oro + 2 madera → 1 lingote (25 s) | 1 fundidor |
| *Duque:* **Forja nivel 2** | — | — | 2 lingotes → 1 armadura (25 s) | 1 herrero |
| *Duque:* **Cuartel** | — | — | 1 peón + 1 armadura + 3 carne → 1 lancero (15 s) | — |

Reglas: tope de productos guardados por edificio (la forja se para con 5 equipos, para no malgastar oro); el cuartel tiene un interruptor "reclutar sí/no" para no perder recolectores sin querer.

### Unidades
| Etapa | Asset |
|---|---|
| Peón | `pawn` con la herramienta de su oficio |
| Guerrero (nivel 1) | `warrior` |
| Lancero (nivel 2, duque) | `lancer` (ataques en 5 direcciones) |
| Enemigos | Las mismas unidades en **rojo**: peones y guerreros al principio, lanceros en oleadas avanzadas |
| Muertes | `legacy/.../dead.png` |

### Oleadas y combate
- Las oleadas salen de los **territorios enemigos vecinos** y crecen sin fin. Contador visible de la próxima oleada.
- Los guerreros defienden solos; para atacar se colocan a la izquierda o a la derecha del objetivo.

### Ascenso = conquista
- **Conquistar un territorio vecino** sube el título: 1 territorio = conde, 2 = duque. El MVP llega **hasta duque**.
- Para conquistar, el jugador coloca un **estandarte de ataque** en un territorio vecino (única orden nueva, estilo Kingdom Two Crowns). Cuando hay soldados suficientes, salen juntos a destruir el campamento rojo. Si fracasan, se pierden.
- Al conquistar: desaparece ese foco de oleadas, pero la frontera toca otros vecinos; se ganan los recursos del territorio, lejos del castillo.
- Antes de lanzar la conquista se muestra un aviso: "al ascender necesitarás X, Y y Z".
- Al ser duque suben las exigencias para forzar la mejora de la cadena:
  - **Recolección:** la mina inicial se agota; el oro está en el territorio nuevo, lejos: hace falta un **almacén** allí y más peones.
  - **Reclutamiento:** el lancero exige **armadura**: oro + madera → **fundición** → lingote → **forja** → armadura. La cadena pasa de dos a tres pasos.
  - **Comida:** cada soldado consume carne de forma continua (1 por minuto). Sin carne, los soldados pierden la mitad de su ataque.
- Los enemigos no reconquistan territorios en el MVP: si llegan, saquean (derrota blanda).
- Tras ser duque las oleadas siguen; el MVP termina ahí como experiencia.

### Derrota
**Derrota blanda** (pendiente de confirmar): el castillo no se destruye, pero si los enemigos llegan a él saquean parte de los recursos, matan peones y dañan edificios (versiones destruidas de la versión antigua del pack). Duele y obliga a reconstruir, pero no borra el progreso.

### Interfaz
- Barra superior: madera, oro, carne, equipo, población (actual/máximo), soldados.
- Panel de oficios con +/− y producción estimada por minuto.
- Panel por edificio con su estado, también como icono sobre el edificio: produciendo (fuego), esperando insumo ("falta oro 0/2"), esperando transporte, salida llena, sin trabajador, sin hueco de población.
- Indicador de cadena (`Oro → Forja → Cuartel → Guerrero`) con el eslabón atascado en rojo.
- **Guardado automático** del estado de la simulación en un archivo local (obligatorio: la partida no se reinicia).
- Si hay tiempo: tocar un guerrero muestra su "historial" (qué forja y qué oro lo equiparon), como texto.

### Queda fuera del MVP (v2)
Más títulos (rey, emperador), absorber territorios de forma pacífica (vasallos), reconquista enemiga, varios asentamientos, caravanas, carreteras y prioridades manuales de transporte, más tiers de armadura, herramientas mejoradas, arte propio, audio, tecnologías, multijugador.

## Equilibrio
No se inventan números: se diseña hacia atrás desde objetivos de experiencia.
1. Definir objetivos (p. ej. "primer guerrero hacia el minuto 3", "un conde bien organizado mantiene 1 guerrero/min con ~10 peones").
2. Calcular ritmos: `ritmo = cantidad / tiempo de ciclo`; recolector: `carga / (2·distancia/velocidad + carga·tiempo por unidad)`; cantidad necesaria = demanda / ritmo de uno.
3. Cadenas con intermedios: modelo de Leontief, `producción total = (I − A)⁻¹ · demanda final`.
4. Transporte: porteadores = flujo · duración ida y vuelta / carga; inventarios ≥ un viaje.
5. Oleadas: leyes de Lanchester (fuerza ≈ número² · calidad) para que ascender sea necesario hacia la oleada prevista.
6. Validar con simulaciones automáticas sin gráficos (bots) y luego jugando.

## Fases y módulos
El plan completo está en **[docs/plan.md](docs/plan.md)**: 15 módulos de simulación (S1–S15), 7 del juego (G1–G7), sus dependencias, y 7 fases con entregables, criterio de cierre y decisiones de cada una.

| Fase | Resultado jugable | Decisión clave |
|---|---|---|
| 0 *(falta medir en el móvil)* | 100 peones con A\* fluidos en el móvil | ~~Pathfinding~~ (A\* propio); ¿sigue Flame? |
| 1 *(hecha)* | Recoger y entregar madera, oro y carne | — |
| 2 *(hecha)* | Crecer la población repartiendo oficios y construyendo | ~~Riverpod o Bloc~~ → Riverpod |
| 3 | Guerreros que salen de la cadena, con atascos visibles y guardado | Objetivos de equilibrio |
| 4 | Defender oleadas con lo producido | Derrota blanda o game over |
| 5 | Conquistar un vecino y ser duque | — |
| 6 | MVP completo y validado | Nombre del proyecto |

## Riesgos
- **Curva de dificultad** con oleadas infinitas: empezar con una fórmula simple de crecimiento y ajustarla con simulaciones y jugando.
- **Rendimiento** en móvil con muchos peones caminando (recolectores + porteadores).
- **Contenido tras el ascenso:** por eso el MVP se queda en duque y se valida si engancha antes de sumar más.
- **Dificultad percibida como castigo:** mitigar con el aviso previo a la conquista y el panel que muestra el cuello de botella.
- **Estilo visual poco distintivo** (pack muy usado): la diferencia tiene que estar en la jugabilidad.

## Decisiones pendientes
- Derrota blanda vs game over con último guardado (se asume blanda hasta confirmar).
- Nombre del proyecto (también el identificador de la app, ahora provisional).
- Objetivos de experiencia para el equilibrio (duración hasta duque, ritmos objetivo).
- Borrar o conservar los archivos del experimento del garrote.

## Convenciones para Claude Code
- Mantener la simulación en Dart puro y testeable; Flame solo dibuja y captura entrada.
- Preguntar antes de decidir lo que aparece en "Decisiones pendientes".
- Trabajar fase a fase según `docs/plan.md`; una fase se cierra cuando cumple su criterio de cierre.
- Respetar los límites entre módulos: la simulación nunca importa nada del juego, y el juego cambia la simulación solo mediante órdenes (`Command`), no tocando su estado directamente.
- Ajustes de sprites: modificar **solo una colección de prueba (azul)**. Las demás variantes de color se generan únicamente cuando la persona apruebe el resultado.
