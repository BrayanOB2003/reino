"""Genera el mapa de prueba de Tiled (fases 0 y 1).

Uso (desde la raíz del proyecto):
    python3 -I tools/maps/generate_test_map.py

Escribe apps/game/assets/tiles/test_island.tmx: una isla de hierba rodeada de agua, con
muros de rocas que obligan al A* a rodear, el castillo, árboles, piedras de oro y ovejas.
Se puede abrir y editar en Tiled; este script solo da un punto de partida reproducible.

Convenciones que lee el juego (packages/simulation/lib/src/map/):
  - Capa de tiles "ground": hierba = transitable, vacío (gid 0) = agua.
  - Capa de objetos "entities": cada objeto ocupa una celda; su `name` es el tipo
    (castle, tree, gold, sheep, rock). El castillo ocupa varias celdas y su puerta
    es la celda debajo del centro.
  - Rectángulo "pasture" en la capa "zones": por dónde pastan las ovejas.
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "apps" / "game" / "assets" / "tiles" / "test_island.tmx"

W, H = 40, 26          # celdas
ISLAND = (2, 2, 37, 23)  # x0, y0, x1, y1 (incluidos)
TILE = 64
COLUMNS = 9             # columnas del tileset tilemap_color_1.png (576 / 64)


def gid(col, row):
    return 1 + row * COLUMNS + col


def ground_gid(x, y):
    x0, y0, x1, y1 = ISLAND
    if not (x0 <= x <= x1 and y0 <= y <= y1):
        return 0
    col = 0 if x == x0 else 2 if x == x1 else 1
    row = 0 if y == y0 else 2 if y == y1 else 1
    return gid(col, row)


entities = []


def add(name, x, y, w=1, h=1):
    entities.append((name, x, y, w, h))


# Castillo: 5×4 celdas (320×256 px), puerta debajo del centro.
add("castle", 17, 9, 5, 4)

# Muros de rocas con huecos: el camino recto no siempre existe.
for y in list(range(4, 11)) + list(range(14, 22)):
    add("rock", 26, y)
for x in range(6, 15):
    add("rock", x, 16)

# Bosque al este (detrás del muro) y un bosquecillo al oeste.
for x, y in [(29, 4), (31, 5), (33, 4), (30, 7), (32, 8), (34, 7), (29, 10), (31, 11), (33, 12), (35, 10),
             (5, 9), (7, 11), (4, 12)]:
    add("tree", x, y)

# Piedras de oro al noroeste.
for x, y in [(5, 4), (7, 3), (9, 5), (11, 4)]:
    add("gold", x, y)

# Ovejas al sur, en su pradera (debajo del muro horizontal).
for x, y in [(9, 19), (11, 20), (13, 19), (10, 21), (14, 21)]:
    add("sheep", x, y)
PASTURE = (6, 18, 17, 22)


def main():
    rows = [",".join(str(ground_gid(x, y)) for x in range(W)) for y in range(H)]
    objs = []
    oid = 1
    for name, x, y, w, h in entities:
        objs.append(f'  <object id="{oid}" name="{name}" x="{x * TILE}" y="{y * TILE}" '
                    f'width="{w * TILE}" height="{h * TILE}"/>')
        oid += 1
    px0, py0, px1, py1 = PASTURE
    pasture = (f'  <object id="{oid}" name="pasture" x="{px0 * TILE}" y="{py0 * TILE}" '
               f'width="{(px1 - px0 + 1) * TILE}" height="{(py1 - py0 + 1) * TILE}"/>')
    oid += 1
    xml = f'''<?xml version="1.0" encoding="UTF-8"?>
<map version="1.10" tiledversion="1.10.2" orientation="orthogonal" renderorder="right-down" width="{W}" height="{H}" tilewidth="{TILE}" tileheight="{TILE}" infinite="0" nextlayerid="4" nextobjectid="{oid}">
 <tileset firstgid="1" name="terrain" tilewidth="{TILE}" tileheight="{TILE}" tilecount="54" columns="{COLUMNS}">
  <image source="terrain/tileset/tilemap_color_1.png" width="576" height="384"/>
 </tileset>
 <layer id="1" name="ground" width="{W}" height="{H}">
  <data encoding="csv">
{(","+chr(10)).join(rows)}
</data>
 </layer>
 <objectgroup id="2" name="entities">
{chr(10).join(objs)}
 </objectgroup>
 <objectgroup id="3" name="zones">
{pasture}
 </objectgroup>
</map>
'''
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(xml)
    print(f"{OUT.relative_to(ROOT)}: {W}×{H} celdas, {len(entities)} entidades")


if __name__ == "__main__":
    main()
