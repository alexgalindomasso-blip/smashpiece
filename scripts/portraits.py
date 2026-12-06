"""Reuse the original GDScript pixel sprites as lightweight launcher portraits."""
import re
from pathlib import Path

root = Path(__file__).resolve().parent.parent
palette_source = (root / "godot/scripts/personajes/palette.gd").read_text()
palette = dict(re.findall(r'"(.)": Color\("(#[a-fA-F0-9]+)"\)', palette_source))

for name in ("luffy", "zoro"):
    source = (root / f"godot/scripts/personajes/{name}/art.gd").read_text()
    block = re.search(r"const SPRITE := \[(.*?)\]", source, re.S).group(1)
    rows = re.findall(r'"([^"]+)"', block)
    pixels = []
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            if key in palette:
                pixels.append(f'<path fill="{palette[key]}" d="M{x} {y}h1v1h-1z"/>')
    height = max(len(rows), 1)
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 {height}" '
        'shape-rendering="crispEdges">' + "".join(pixels) + "</svg>"
    )
    (root / f"public/{name}.svg").write_text(svg)
