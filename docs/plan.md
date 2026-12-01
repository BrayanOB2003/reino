# Plan del proyecto: módulos y fases

Este documento divide el MVP (definido en `CLAUDE.md`) en **módulos** (qué piezas tiene el sistema y quién depende de quién) y **fases** (en qué orden se construyen y cuándo se da cada una por terminada).

Regla general: **cada fase termina con algo jugable** y con tests de la simulación en verde. No se empieza una fase sin cerrar las decisiones que la bloquean.

---

## 1. Módulos

### 1.1 Simulación (`packages/simulation`, Dart puro)
No depende de Flutter ni de Flame. Cada módulo es una carpeta en `lib/src/`.

| Id | Módulo | Carpeta | Responsabilidad |
|---|---|---|---|
| S1 | **Núcleo** | `core/` | Bucle de ticks fijos, `Realm` (estado de la partida), posiciones, identificadores, azar con semilla, carga de `balance.json` |
| S2 | **Mapa y territorios** | `map/` | Cuadrícula de tiles (transitable o no), territorios y su dueño, colocación de nodos de recursos. Lee los datos exportados del mapa de Tiled |
| S3 | **Pathfinding** | `pathfinding/` | A\* sobre la cuadrícula de 64. *Decisión pendiente: paquete o propio (fase 0)* |
| S4 | **Recursos naturales** | `resources/` | Árboles (se agotan y vuelven a crecer), oro (finito), ovejas (se reproducen si quedan 2 o más) |
| S5 | **Población** | `population/` | Nacimiento de peones en el castillo (cuesta carne, necesita hueco), límite por casas, peón gratis si no queda ninguno |
| S6 | **Oficios** | `jobs/` | Reparto de peones por oficio y el comportamiento de cada uno: leñador, minero, pastor, constructor, porteador, herrero, fundidor |
| S7 | **Logística** | `logistics/` | Almacén global con puntos de entrega, inventarios de entrada y salida por edificio, pedidos y reparto de porteadores |
| S8 | **Producción** | `production/` | Edificios, recetas, ciclos y **estado de atasco** de cada edificio (falta insumo, sin transporte, salida llena, sin trabajador, sin hueco) |
| S9 | **Construcción** | `construction/` | Validar dónde se puede construir, costes, progreso de obra |
| S10 | **Combate** | `combat/` | Unidades militares, vida y daño, elegir objetivo, colocarse a un lado del objetivo, consumo de carne de los soldados y penalización sin comida |
| S11 | **Oleadas** | `waves/` | Generar enemigos desde cada territorio enemigo vecino y la curva de crecimiento |
| S12 | **Progresión** | `progression/` | Estandarte de ataque, conquista de campamentos, títulos (conde → duque), requisitos y aviso previo |
| S13 | **Derrota blanda** | `raid/` | Saqueo de recursos, muerte de peones y daño a edificios cuando los enemigos llegan al castillo |
| S14 | **Persistencia** | `persistence/` | Guardar y cargar todo el `Realm` (JSON), con versión del formato |
| S15 | **Análisis de equilibrio** | `analysis/` | Calculadora de ritmos (ritmos, Leontief, porteadores) y partidas automáticas sin gráficos (bots) |

### 1.2 Juego (`apps/game`, Flutter + Flame)
Solo dibuja el estado de la simulación y captura la entrada del jugador.

| Id | Módulo | Carpeta | Responsabilidad |
|---|---|---|---|
| G1 | **Bucle y puente** | `lib/` (raíz) | `ReinoGame`: avanza la simulación con pasos fijos y expone su estado a la interfaz. Conectado a la interfaz con Riverpod (decidido en la fase 2) |
| G2 | **Mapa** | `lib/map/` | Dibujar el mapa de Tiled (`flame_tiled`), territorios y fronteras |
| G3 | **Unidades y edificios** | `lib/components/` | Sprites animados, volteo izquierda/derecha, orden de dibujo por altura, iconos de estado sobre edificios |
| G4 | **Catálogo de animaciones** | `lib/animation/` | Leer `animations.json` y crear las animaciones de Flame, para no repetir tamaños ni número de fotogramas en el código |
| G5 | **Cámara y entrada** | `lib/input/` | Mover y hacer zoom, tocar edificios, modo colocar edificio, colocar el estandarte |
| G6 | **Interfaz** | `lib/ui/` | Barra de recursos, panel de oficios, menú de construcción, panel de edificio, indicador de cadena, pantallas de aviso, ascenso y elección de territorio |
| G7 | **Plataforma** | `lib/platform/` | Ruta del archivo de guardado, guardar al pasar a segundo plano, pausa |

### 1.3 Datos y herramientas

| Id | Módulo | Dónde | Responsabilidad |
|---|---|---|---|
| D1 | **Mapa** | `apps/game/assets/maps/` | Mapa de Tiled con capas de suelo, obstáculos, territorios y nodos de recursos |
| D2 | **Equilibrio** | `apps/game/assets/data/balance.json` | Todos los números del juego |
| D3 | **Animaciones** | `assets/animations.json` | Cómo cortar cada sprite (ya existe) |
| T1 | **Visor de sprites** | `tools/sprite_viewer/` | Ya existe |
| T2 | **Organizador de assets** | `tools/organize_assets.py` | Ya existe |

### 1.4 Dependencias

```
                     S1 Núcleo
                         │
          ┌──────────────┼───────────────┐
       S2 Mapa      S4 Recursos     S14 Persistencia (lee todo)
          │              │
     S3 Pathfinding      │
          │              │
          └──────┬───────┘
             S6 Oficios ◄─── S5 Población
                 │
     ┌───────────┼────────────┐
 S7 Logística  S9 Construcción │
     │                         │
 S8 Producción ────────► S10 Combate ◄── S11 Oleadas
                               │
                        S12 Progresión ── S13 Derrota blanda

 S15 Análisis usa S1–S13 sin gráficos.
 Juego: G1 lee el Realm (S1) ─► G2–G7 dibujan y envían órdenes.
```

Reglas:
- La simulación **nunca** importa nada del juego.
- El juego **no cambia el estado** de la simulación directamente: envía **órdenes** (`Command`: asignar oficio, construir, colocar estandarte, reclutar sí/no) que la simulación aplica en el siguiente tick. Así el guardado, las repeticiones y los bots usan el mismo camino.
- Ningún número de equilibrio vive en el código: todos van en D2.

---

## 2. Fases

Cada fase lista: objetivo, módulos que toca, entregables, **criterio de cierre** y decisiones que hay que tomar antes o durante.

### Fase 0: Prueba técnica *(código hecho; falta medir en el móvil)*
- **Objetivo:** saber si Flutter + Flame aguantan el juego en el móvil antes de construir nada más.
- **Módulos:** S1, S2, S3, G1, G2, G3, D1.
- **Entregables:**
  - ✅ Mapa de Tiled con obstáculos, cargado con `flame_tiled` (y leído por la simulación).
  - ✅ A\* propio sobre la cuadrícula, con tests.
  - ✅ `lib/main_benchmark.dart`: N peones caminando a destinos al azar, con FPS y coste del A\*.
  - ✅ Simulación sin gráficos: 100 peones ≈ 18 µs por tick, 300 peones ≈ 47 µs (presupuesto por fotograma: 16 667 µs).
  - ⏳ Medir FPS en el móvil de pruebas en modo release.
- **Criterio de cierre:** 100 peones con A\* a **60 FPS estables** (mínimo 45) en el móvil de pruebas, en modo release.
- **Decisiones:** ~~paquete de pathfinding o A\* propio~~ → **A\* propio**; si Flame sigue (si no, replantear con Godot o libGDX).

### Fase 1: Recolección *(hecha)*
- **Objetivo:** el ciclo básico de recoger y entregar, con los tres recursos.
- **Módulos:** S4, S6 (leñador, minero, pastor), G3, G4, G6 (barra de recursos).
- **Entregables:**
  - ✅ Árboles que se agotan y vuelven a crecer; oro finito; ovejas que pastan y se reproducen.
  - ✅ Leñador, minero y pastor; como mucho dos peones por nodo (uno a cada lado).
  - ✅ Catálogo de animaciones leído de `animations.json`.
  - ✅ Barra de recursos con iconos.
- **Criterio de cierre:** el tiempo de entrega medido en la simulación coincide con la fórmula de ritmos (test); los tres recursos se ven funcionar en pantalla.

### Fase 2: Población, oficios y construcción *(hecha)*
- **Objetivo:** el jugador gestiona: reparte peones y construye.
- **Módulos:** S5, S6 (constructor), S9, G5, G6 (panel de oficios, menú de construcción).
- **Entregables:**
  - ✅ Peones que nacen en el castillo con carne y hueco de población (uno gratis si no queda ninguno).
  - ✅ Casas que suben el límite (solo casas en esta fase; forja y cuartel llegan en la fase 3 con su producción).
  - ✅ Panel de oficios con +/− (el jugador fija cuántos quiere en cada oficio; el resto construye).
  - ✅ Colocar casas con vista previa; los peones sin oficio las construyen (varios a la vez van más rápido).
  - ✅ Órdenes (`Command`) del juego a la simulación; se aplican en el siguiente tick.
  - ✅ Cámara: arrastrar, pellizcar y rueda del ratón.
- **Criterio de cierre:** se puede jugar 10 minutos creciendo de 3 a ~15 peones solo con decisiones de oficios y casas.
- **Decisiones:** ~~Riverpod o Bloc~~ → **Riverpod**.

### Fase 3: La cadena de producción
- **Objetivo:** el corazón del juego: oro y madera → forja → equipo → cuartel → guerrero, con transporte.
- **Módulos:** S7, S8, S6 (porteador, herrero), S14, S15 (calculadora), G6 (panel de edificio, indicador de cadena), G7.
- **Entregables:**
  - Forja con herrero, cuartel con interruptor de reclutar.
  - Inventarios por edificio y porteadores.
  - Estados de atasco en el panel y como icono sobre el edificio; indicador de cadena.
  - **Guardado automático** y carga.
  - Calculadora de equilibrio y primeros objetivos de experiencia.
- **Criterio de cierre:** al quitar mineros, el panel señala el atasco correcto ("falta oro"); al quitar porteadores, señala "esperando transporte"; la partida se guarda y se recupera igual (test de ida y vuelta).
- **Decisiones:** objetivos de experiencia para el equilibrio (p. ej., primer guerrero hacia el minuto 3).

### Fase 4: Combate y oleadas
- **Objetivo:** la cadena tiene un propósito: defender el reino.
- **Módulos:** S10, S11, S13, G3 (unidades rojas, muertes), G6 (contador de la próxima oleada).
- **Entregables:**
  - Guerreros que defienden solos colocándose a un lado del enemigo.
  - Enemigos rojos que salen de los territorios vecinos, con curva de crecimiento.
  - Derrota blanda: saqueo, muertes y edificios dañados.
- **Criterio de cierre:** con la cadena funcionando se aguanta hasta la oleada objetivo; sin la forja, no. Comprobado con bots (S15) y jugando.
- **Decisiones:** **derrota blanda o game over** (confirmar); fórmula de crecimiento de oleadas.

### Fase 5: Territorios, conquista y ascenso a duque
- **Objetivo:** la progresión: conquistar un vecino rompe la cadena y obliga a mejorarla.
- **Módulos:** S2 (5 territorios), S12, S7 (almacén), S8 (fundición, armadura), S10 (lancero, consumo de carne), G2 (fronteras), G5 (estandarte), G6 (aviso y pantalla de ascenso).
- **Entregables:**
  - Mapa de 5 territorios con campamentos rojos.
  - Estandarte de ataque y conquista.
  - Título de duque y sus tres presiones: almacén lejano, fundición → lingote → armadura → lancero, y consumo continuo de carne.
- **Criterio de cierre:** una partida completa de conde a duque; el aviso previo muestra lo que se necesitará; tras ascender, la cadena se atasca de forma visible hasta reorganizarla.

### Fase 6: Pulido y validación del MVP
- **Objetivo:** que la experiencia completa se entienda y enganche.
- **Módulos:** G6 (elección de territorio inicial, historial del guerrero), G3 (retroalimentación visual), S15 (ajuste con bots).
- **Entregables:**
  - Elección del territorio inicial entre 3.
  - Historial del guerrero (texto).
  - Ajuste final del equilibrio con bots y partidas de prueba.
- **Criterio de cierre:** personas que no conocen el juego llegan a duque y entienden por qué su cadena se atascó.
- **Decisiones:** nombre del proyecto (e identificador de la app); siguiente paso tras el MVP (arte propio, más títulos).

### Resumen

| Fase | Resultado jugable | Decisión clave |
|---|---|---|
| 0 *(falta medir en el móvil)* | 100 peones con A\* fluidos en el móvil | ~~Pathfinding~~ → A\* propio; ¿sigue Flame? |
| 1 *(hecha)* | Recoger y entregar madera, oro y carne | — |
| 2 *(hecha)* | Crecer la población repartiendo oficios y construyendo | ~~Riverpod o Bloc~~ → Riverpod |
| 3 | Guerreros que salen de la cadena, con atascos visibles y guardado | Objetivos de equilibrio |
| 4 | Defender oleadas con lo producido | Derrota blanda o game over |
| 5 | Conquistar un vecino y ser duque | — |
| 6 | MVP completo y validado | Nombre del proyecto |
