"""Copia los paquetes de Tiny Swords de Descargas al proyecto, ordenados y renombrados.

Uso (desde la raíz del proyecto):
    python3 -I tools/organize_assets.py [--downloads ~/Downloads] [--force]

Qué hace:
  1. Copia los paquetes originales SIN TOCAR a assets/_source/ (referencia para comparar).
  2. Crea assets/images/ (PNG) y assets/aseprite/ con rutas en snake_case, sin espacios,
     agrupadas por uso en el juego. Esta es la copia de trabajo: aquí se editan los assets.
  3. Escribe assets/source_map.json: ruta de trabajo -> ruta original. El visor lo usa para
     comparar "original vs. editado".

No sobrescribe archivos de trabajo existentes (para no pisar ediciones) salvo con --force.
"""

import argparse
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"

PACKS = {
    # nombre en _source        carpeta en Descargas
    "tiny_swords_free": "Tiny Swords (Free Pack)",
    "tiny_swords_legacy_010": "Tiny Swords (Update 010)",
}


def norm(segment: str) -> str:
    """'Pawn_Idle Axe' -> 'pawn_idle_axe', 'House1' -> 'house_1'."""
    s = segment.strip()
    s = re.sub(r"\(([^)]*)\)", r"\1", s)          # quita paréntesis, conserva el texto
    s = re.sub(r"([a-z])([A-Z])", r"\1_\2", s)     # DownRight -> Down_Right
    s = s.lower()
    s = re.sub(r"([a-z])(\d)", r"\1_\2", s)        # house1 -> house_1
    s = re.sub(r"[^a-z0-9.]+", "_", s)
    s = re.sub(r"_+", "_", s).strip("_")
    s = s.replace("_.", ".")
    return s


def strip_prefix(name: str, prefix: str) -> str:
    return name[len(prefix) + 1:] if name.startswith(prefix + "_") else name


def map_free(rel: Path) -> Path | None:
    """Ruta relativa dentro del Free Pack -> ruta relativa dentro de assets/ (images o aseprite)."""
    parts = rel.parts
    name = norm(rel.name)
    ext = rel.suffix.lower()
    kind = "aseprite" if ext == ".aseprite" else "images"

    if parts[0] == "Units":
        if parts[1].startswith("Units (aseprite"):
            return Path("aseprite/units") / name
        color = norm(parts[1].replace(" Units", ""))
        unit = norm(parts[2])
        return Path(kind) / "units" / color / unit / strip_prefix(name, unit)

    if parts[0] == "Buildings":
        color = norm(parts[1].replace(" Buildings", ""))
        return Path(kind) / "buildings" / color / name

    if parts[0] == "Particle FX":
        return Path(kind) / "fx" / name

    if parts[0] == "Terrain":
        if parts[1] == "Resources":
            # Terrain/Resources/Wood/Trees/Tree1.png -> resources/wood/tree_1.png
            return Path(kind) / "resources" / norm(parts[2]) / name
        if parts[1] == "Tileset":
            return Path(kind) / "terrain" / "tileset" / name
        if parts[1] == "Decorations":
            return Path(kind) / "terrain" / "decorations" / norm(parts[2]) / name

    if parts[0] == "UI Elements":
        if parts[1] == "UI Banners from the store page":
            return Path(kind) / "ui" / "store_banners" / norm(parts[2]) / name
        return Path(kind) / "ui" / norm(parts[2]) / name

    return None


def map_legacy(rel: Path) -> Path:
    """La versión antigua va entera bajo legacy/, con rutas normalizadas."""
    kind = "aseprite" if rel.suffix.lower() == ".aseprite" else "images"
    return Path(kind) / "legacy" / Path(*[norm(p) for p in rel.parts])


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--downloads", default=str(Path.home() / "Downloads"))
    ap.add_argument("--force", action="store_true", help="sobrescribe la copia de trabajo")
    args = ap.parse_args()

    downloads = Path(args.downloads).expanduser()
    source_map: dict[str, str] = {}
    copied = skipped = 0

    for pack, folder in PACKS.items():
        src_root = downloads / folder
        if not src_root.is_dir():
            print(f"No encuentro {src_root}", file=sys.stderr)
            return 1

        # 1. Copia original intacta
        pristine = ASSETS / "_source" / pack
        if not pristine.exists():
            shutil.copytree(src_root, pristine, ignore=shutil.ignore_patterns(".DS_Store"))
            print(f"Original copiado en {pristine.relative_to(ROOT)}")

        # 2. Copia de trabajo ordenada
        for f in sorted(pristine.rglob("*")):
            if not f.is_file() or f.suffix.lower() not in (".png", ".aseprite"):
                continue  # .DS_Store, .zip internos, etc. Siguen en _source/
            rel = f.relative_to(pristine)
            dest_rel = map_free(rel) if pack == "tiny_swords_free" else map_legacy(rel)
            if dest_rel is None:
                print(f"  sin regla, se omite: {rel}")
                continue
            dest = ASSETS / dest_rel
            key = dest_rel.as_posix()
            if key in source_map:
                print(f"  ¡colisión de nombres! {key}", file=sys.stderr)
                return 1
            source_map[key] = (Path("_source") / pack / rel).as_posix()
            if dest.exists() and not args.force:
                skipped += 1
                continue
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(f, dest)
            copied += 1

    (ASSETS / "source_map.json").write_text(
        json.dumps(dict(sorted(source_map.items())), indent=2, ensure_ascii=False) + "\n"
    )
    print(f"Copiados {copied}, sin tocar {skipped} (ya existían). Mapa: assets/source_map.json")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
