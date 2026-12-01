"""Peón soldado con garrote: parte de las animaciones del hacha.

Uso (desde la raíz del proyecto):
    python3 -I tools/edits/club.py          # solo azul, para probar ajustes
    python3 -I tools/edits/club.py --all    # los 5 colores, cuando el resultado está aprobado

Entrada:  assets/images/units/<color>/pawn/{idle_axe,run_axe,interact_axe}.png
Salida:   assets/images/units/<color>/pawn/{idle_club,run_club,attack_club}.png

Regla: el sprite queda IGUAL al original salvo el arma y la boca.
  1. Quita la hoja metálica del hacha. En reposo y al correr, lo que tapaba la hoja se recupera
     del mismo fotograma del peón sin herramienta (idle.png / run.png), así las piernas y el
     cuerpo quedan exactamente como en el original.
  2. Dibuja un garrote tradicional: un tronco cónico que sigue la línea del mango (fino en la
     mano, gordo en la punta), por detrás de las manos, con contorno, luz y nudos.
  3. Cara seria al estilo del arquero del pack: se quita la sonrisa y los ojos no se tocan.
  4. Comprueba que ningún píxel fuera del arma y la boca ha cambiado; si alguno cambió, falla.

Para ajustar el resultado, cambia los PARÁMETROS de abajo y vuelve a ejecutar.
"""

import json
import math
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets"
UNITS = ASSETS / "images" / "units"

# ---------------- PARÁMETROS ----------------

# Los ajustes se prueban solo en azul; el resto se genera con --all cuando está aprobado.
TEST_COLORS = ["blue"]
ALL_COLORS = ["blue", "red", "black", "yellow", "purple"]

# animación de origen -> (animación de destino, peón sin herramienta en la misma pose o None)
SHEETS = {
    "idle_axe": ("idle_club", "idle"),
    "run_axe": ("run_club", "run"),
    "interact_axe": ("attack_club", None),
}
FRAME = 192

# Fotogramas sin garrote nuevo (índice desde 0). En el 3.º del ataque el arma es solo un
# borrón blanco de movimiento, que sirve igual para el garrote.
KEEP_WEAPON_FRAMES = {"interact_axe": [2]}

METAL = {(218, 243, 238), (160, 179, 182), (105, 119, 127)}  # hoja del hacha
BLADE_MARKER = (105, 119, 127)  # solo las zonas con este gris oscuro son hoja (no la estela)
SLASH_LIGHT = (218, 243, 238)   # brillo de la hoja, que también usa la estela del golpe
OUTLINE = (22, 28, 46)

# Garrote: tronco cónico a lo largo del mango del hacha (del pomo al remate) y más allá.
HANDLE_WOOD = {(218, 181, 112), (180, 129, 80), (134, 99, 83), (101, 72, 72)}  # mango del hacha
CLUB_START = 0.25   # dónde empieza a verse: 0 = pomo del mango, 1 = remate
CLUB_EXTEND = 10.0  # cuánto sobresale más allá del remate, en píxeles
CLUB_R_GRIP = 1.6   # radio junto a la mano
CLUB_R_TIP = 4.6    # radio en la punta
WOOD_LIGHT = (180, 129, 80)
WOOD_MID = (134, 99, 83)
WOOD_DARK = (101, 72, 72)
WOOD_KNOT = (71, 52, 55)
LIGHT_DIR = (-0.6, -0.8)  # de dónde viene la luz (arriba a la izquierda)
KNOTS = 3

# Cara
SKIN = {(239, 225, 171), (200, 168, 118)}
REMOVE_SMILE = True  # cara seria como la del arquero: ojos intactos, sin sonrisa

# --------------------------------------------


def neighbors8(x, y):
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            if dx or dy:
                yield x + dx, y + dy


def neighbors4(x, y):
    return ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))


def components(points, diag=True):
    pts, seen = set(points), set()
    for p in points:
        if p in seen:
            continue
        stack, comp = [p], []
        seen.add(p)
        while stack:
            q = stack.pop()
            comp.append(q)
            for n in (neighbors8(*q) if diag else neighbors4(*q)):
                if n in pts and n not in seen:
                    seen.add(n)
                    stack.append(n)
        yield comp


def frame_pixels(x0, h):
    return ((x, y) for y in range(h) for x in range(x0, x0 + FRAME))


# ---------- quitar la hoja ----------

def blade_pixels(opx, x0, h):
    metal = [p for p in frame_pixels(x0, h) if opx[p][3] and opx[p][:3] in METAL]
    blade = []
    for comp in components(metal):
        if not any(opx[p][:3] == BLADE_MARKER for p in comp):
            continue
        # El brillo claro es también el color de la estela del golpe. Solo cuenta como hoja si
        # está pegado a los grises de la hoja; el resto es estela y se queda.
        shade = {p for p in comp if opx[p][:3] != SLASH_LIGHT}
        for p in comp:
            if p in shade or any((p[0] + dx, p[1] + dy) in shade
                                 for dx in range(-2, 3) for dy in range(-2, 3)):
                blade.append(p)
    return blade


def blade_outline(opx, blade, x0, h):
    """Contorno propio de la hoja: píxeles oscuros pegados a la hoja que no tocan ninguna otra
    parte sólida del dibujo. No se propaga: las piernas y el cuerpo no se tocan."""
    bset = set(blade)
    out = set()
    for p in {n for b in blade for n in neighbors8(*b)}:
        if not (x0 <= p[0] < x0 + FRAME and 0 <= p[1] < h) or p in bset:
            continue
        if opx[p][3] != 255 or opx[p][:3] != OUTLINE:
            continue
        others = [n for n in neighbors4(*p) if n not in bset and opx[n][3] == 255 and opx[n][:3] != OUTLINE]
        if not others:
            out.add(p)
    return out


def remove_blade(px, opx, rpx, blade, outline):
    """Borra hoja y su contorno. Con sprite de referencia (peón sin herramienta en la misma pose)
    se copia lo que había debajo; sin referencia queda transparente."""
    for p in list(blade) + list(outline):
        px[p] = rpx[p] if rpx is not None else (0, 0, 0, 0)
    touched = set(blade) | set(outline)
    if rpx is None:
        # huecos que la hoja tapaba sobre el cuerpo: color vecino más común
        for p in blade:
            cols = [px[n] for n in neighbors8(*p) if px[n][3] == 255]
            if len(cols) >= 6:
                px[p] = Counter(cols).most_common(1)[0][0]
        # Restos de contorno de la hoja: trocitos oscuros sueltos a 2 px o menos de donde estaba
        # la hoja que ya no bordean nada. Solo en esa franja, para no tocar piernas ni cuerpo.
        bset = set(blade)
        zone = {(x + dx, y + dy) for x, y in blade for dx in range(-2, 3) for dy in range(-2, 3)} - bset
        changed = True
        while changed:
            changed = False
            for p in zone:
                if px[p][3] != 255 or px[p][:3] != OUTLINE:
                    continue
                if not any(px[n][3] == 255 and px[n][:3] != OUTLINE for n in neighbors4(*p)):
                    px[p] = (0, 0, 0, 0)
                    touched.add(p)
                    changed = True
    return touched


# ---------- garrote ----------

def handle_ends(opx, x0, h, blade):
    """Extremos del mango del hacha: (pomo, remate junto a la hoja)."""
    wood = [p for p in frame_pixels(x0, h) if opx[p][3] == 255 and opx[p][:3] in HANDLE_WOOD]
    parts = [(sum(x for x, _ in c) / len(c), sum(y for _, y in c) / len(c)) for c in components(wood)]
    if len(parts) < 2:
        return None
    bx = sum(x for x, _ in blade) / len(blade)
    by = sum(y for _, y in blade) / len(blade)
    cap = min(parts, key=lambda p: (p[0] - bx) ** 2 + (p[1] - by) ** 2)
    butt = max(parts, key=lambda p: (p[0] - cap[0]) ** 2 + (p[1] - cap[1]) ** 2)
    return butt, cap


def draw_club(px, butt, cap, paintable):
    """Cono de madera de 'butt' hacia 'cap' y más allá. Devuelve los píxeles pintados."""
    ux, uy = cap[0] - butt[0], cap[1] - butt[1]
    length = math.hypot(ux, uy) or 1
    ux, uy = ux / length, uy / length
    vx, vy = -uy, ux
    ax, ay = butt[0] + ux * length * CLUB_START, butt[1] + uy * length * CLUB_START
    total = length * (1 - CLUB_START) + CLUB_EXTEND
    tx, ty = ax + ux * total, ay + uy * total

    def radius(t):
        return CLUB_R_GRIP + (CLUB_R_TIP - CLUB_R_GRIP) * t

    def inside(x, y):
        t = max(0.0, min(1.0, ((x - ax) * ux + (y - ay) * uy) / total))
        qx, qy = ax + ux * total * t, ay + uy * total * t
        return math.hypot(x - qx, y - qy) <= radius(t), t

    r = int(CLUB_R_TIP) + 2
    shape = {}
    for x in range(int(min(ax, tx)) - r, int(max(ax, tx)) + r + 1):
        for y in range(int(min(ay, ty)) - r, int(max(ay, ty)) + r + 1):
            ok, t = inside(x + 0.5, y + 0.5)
            if ok:
                shape[(x, y)] = t
    lx, ly = LIGHT_DIR
    side_light = vx * lx + vy * ly
    painted = set()
    for (x, y), t in shape.items():
        if not paintable(x, y):
            continue
        if any(nb not in shape for nb in neighbors4(x, y)):
            col = OUTLINE
        else:
            q = ((x + 0.5 - ax) * vx + (y + 0.5 - ay) * vy) / radius(t)
            lit = q * (1 if side_light > 0 else -1)
            col = WOOD_LIGHT if lit > 0.35 else WOOD_DARK if lit < -0.4 else WOOD_MID
        px[x, y] = (*col, 255)
        painted.add((x, y))
    for i in range(KNOTS):
        t = 0.45 + 0.45 * (i + 0.5) / KNOTS
        side = 1 if i % 2 else -1
        k = (int(ax + ux * total * t + vx * side * radius(t) * 0.35),
             int(ay + uy * total * t + vy * side * radius(t) * 0.35))
        if k in painted and px[k][:3] != OUTLINE:
            px[k] = (*WOOD_KNOT, 255)
    return painted


# ---------- cara ----------

def remove_smile(px, x0, h):
    """Quita la sonrisa (la mancha oscura grande dentro de la cara). Devuelve los píxeles tocados.
    Los ojos (manchas de 2×2) no se tocan. Si la cara no es la sonriente, no hace nada."""
    skin = [p for p in frame_pixels(x0, h) if px[p][3] == 255 and px[p][:3] in SKIN]
    if not skin:
        return set()
    face = set(max(components(skin, diag=False), key=len))
    xs = [x for x, _ in face]
    ys = [y for _, y in face]
    bx0, bx1, by0, by1 = min(xs), max(xs), min(ys), max(ys)
    feats = []
    for y in range(by0, by1 + 1):
        for x in range(bx0, bx1 + 1):
            if (x, y) in face or px[x, y][:3] != OUTLINE:
                continue
            if (any((i, y) in face for i in range(bx0, x)) and any((i, y) in face for i in range(x + 1, bx1 + 1))
                    and any((x, j) in face for j in range(by0, y)) and any((x, j) in face for j in range(y + 1, by1 + 1))):
                feats.append((x, y))
    comps = list(components(feats))
    eyes = [c for c in comps if len(c) == 4]
    mouths = [c for c in comps if len(c) >= 8]
    if len(eyes) != 2 or len(mouths) != 1:
        return set()  # otra expresión (p. ej. el esfuerzo del ataque): se deja como está
    mouth = set(mouths[0])
    # se rellena de fuera hacia dentro con el tono de piel vecino
    todo, filled = set(mouth), set(face)
    while todo:
        step = {}
        for p in todo:
            around = [px[n][:3] for n in neighbors4(*p) if n in filled]
            if around:
                step[p] = Counter(around).most_common(1)[0][0]
        if not step:
            break
        for p, col in step.items():
            px[p] = (*col, 255)
        filled |= set(step)
        todo -= set(step)
    return mouth


# ---------- todo junto ----------

def convert(src: Path, dest: Path, ref: Path | None, keep_weapon=()):
    im = Image.open(src).convert("RGBA")
    orig = im.copy()
    px, opx = im.load(), orig.load()
    rpx = Image.open(ref).convert("RGBA").load() if ref and ref.exists() else None
    w, h = im.size
    report = []
    for f in range(w // FRAME):
        x0 = f * FRAME
        allowed = set()
        club = smile = False
        if f not in keep_weapon:
            blade = blade_pixels(opx, x0, h)
            ends = handle_ends(opx, x0, h, blade) if blade else None
            if ends:
                outline = blade_outline(opx, blade, x0, h)
                touched = remove_blade(px, opx, rpx, blade, outline)
                weapon = touched | {
                    p for p in frame_pixels(x0, h) if opx[p][3] == 255 and opx[p][:3] in HANDLE_WOOD}

                def paintable(x, y, x0=x0, weapon=weapon):
                    if not (x0 <= x < x0 + FRAME and 0 <= y < h):
                        return False
                    return px[x, y][3] == 0 or (x, y) in weapon

                allowed |= touched | draw_club(px, *ends, paintable)
                club = True
        if REMOVE_SMILE:
            mouth = remove_smile(px, x0, h)
            allowed |= mouth
            smile = bool(mouth)
        # Comprobación: fuera del arma y la boca, el fotograma es idéntico al original.
        stray = [p for p in frame_pixels(x0, h) if px[p] != opx[p] and p not in allowed]
        if stray:
            raise SystemExit(f"{dest.name} fotograma {f}: {len(stray)} píxeles cambiados fuera del arma y la boca")
        report.append(("G" if club else "-") + ("C" if smile else "-"))
    dest.parent.mkdir(parents=True, exist_ok=True)
    im.save(dest)
    return report


def main() -> None:
    colors = ALL_COLORS if "--all" in sys.argv else TEST_COLORS
    derived_file = ASSETS / "derived_map.json"
    derived = json.loads(derived_file.read_text()) if derived_file.exists() else {}
    for color in colors:
        pawn = UNITS / color / "pawn"
        for src_name, (dest_name, ref_name) in SHEETS.items():
            src, dest = pawn / f"{src_name}.png", pawn / f"{dest_name}.png"
            ref = pawn / f"{ref_name}.png" if ref_name else None
            report = convert(src, dest, ref, KEEP_WEAPON_FRAMES.get(src_name, ()))
            # el visor lo usa para comparar el resultado con el sprite del que sale
            derived[dest.relative_to(ASSETS).as_posix()] = src.relative_to(ASSETS).as_posix()
            print(f"{dest.relative_to(ROOT)}: {' '.join(report)}  (G = garrote, C = cara seria)")
    derived_file.write_text(json.dumps(dict(sorted(derived.items())), indent=2) + "\n")


if __name__ == "__main__":
    main()
