#!/usr/bin/env python3
"""Genera PNG + escena.tscn de personajes y objetos editables en Godot 2D."""
from __future__ import annotations

import re
import struct
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GODOT = ROOT / "godot/scripts"
PERS = GODOT / "personajes"
OBJS = GODOT / "objetos"


def parse_palette() -> dict[str, tuple[int, int, int, int]]:
    text = (PERS / "palette.gd").read_text()
    out = {}
    for key, hx in re.findall(r'"(.)": Color\("#([a-fA-F0-9]+)"\)', text):
        r, g, b = int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16)
        out[key] = (r, g, b, 255)
    return out


def parse_sprite(name: str) -> list[str]:
    text = (PERS / name / "art.gd").read_text()
    block = re.search(r"const SPRITE := \[(.*?)\]", text, re.S).group(1)
    return re.findall(r'"([^"]+)"', block)


def write_png(path: Path, width: int, height: int, rgba: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = b"".join(b"\x00" + rgba[y * width * 4 : (y + 1) * width * 4] for y in range(height))
    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b"")
    path.write_bytes(png)


def sprite_to_png(name: str, palette: dict) -> tuple[int, int]:
    rows = parse_sprite(name)
    w, h = len(rows[0]), len(rows)
    pixels = bytearray(w * h * 4)
    for y, row in enumerate(rows):
        for x, key in enumerate(row):
            i = (y * w + x) * 4
            if key == "." or key not in palette:
                pixels[i : i + 4] = b"\x00\x00\x00\x00"
            else:
                pixels[i : i + 4] = bytes(palette[key])
    out = PERS / name / "sprite.png"
    write_png(out, w, h, bytes(pixels))
    print(f"wrote {out} ({w}x{h})")
    return w, h


def color(hx: str) -> str:
    h = hx.lstrip("#")
    r, g, b = int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255
    return f"Color({r:.4f}, {g:.4f}, {b:.4f}, 1)"


def write_personaje_scene(name: str, w: int, h: int, normal: float, special: float) -> None:
    anim = f"res://scripts/personajes/{name}/personaje.gd"
    tex = f"res://scripts/personajes/{name}/sprite.png"
    atk = f"res://scripts/personajes/{name}/ataque.tscn"
    jump = f"res://scripts/personajes/{name}/salto.tscn"
    path = PERS / name / "escena.tscn"
    # Sprite centered: offset so feet (bottom) sit on parent origin. scale 2x.
    cuerpo_y = -h  # with scale 2 and centered: half-height in local = h; use position (0,-h) with scale 2 → bottom at 0
    # Actually: Sprite2D centered, scale (2,2), texture hxw. Geometric center at node pos.
    # Bottom edge at pos.y + h (texture half-height). Want bottom at 0 → pos.y = -h.
    text = f"""[gd_scene load_steps=5 format=3]

[ext_resource type="Script" path="{anim}" id="1"]
[ext_resource type="Texture2D" path="{tex}" id="2"]
[ext_resource type="PackedScene" path="{atk}" id="3"]
[ext_resource type="PackedScene" path="{jump}" id="4"]

[node name="Personaje" type="Node2D"]
script = ExtResource("1")
normal_reach = {normal}
special_reach = {special}

[node name="Cuerpo" type="Sprite2D" parent="."]
position = Vector2(0, {-h})
scale = Vector2(2, 2)
texture = ExtResource("2")
texture_filter = 0

[node name="Ataque" parent="." instance=ExtResource("3")]
visible = false

[node name="Salto" parent="." instance=ExtResource("4")]
visible = false
"""
    path.write_text(text)
    print(f"wrote {path}")


def write_ataque_luffy() -> None:
    folder = PERS / "luffy"
    script = "res://scripts/personajes/luffy/ataque.gd"
    path = folder / "ataque.tscn"
    path.write_text(
        f"""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="{script}" id="1"]

[node name="Ataque" type="Node2D"]
script = ExtResource("1")

[node name="Contorno" type="Line2D" parent="."]
width = 11.0
default_color = {color("#8e5d46")}
points = PackedVector2Array(4, -29, 64, -29)

[node name="Piel" type="Line2D" parent="."]
width = 9.0
default_color = {color("#efb786")}
points = PackedVector2Array(4, -33, 64, -33)

[node name="Puno" type="Polygon2D" parent="."]
color = {color("#f2c496")}
polygon = PackedVector2Array(57, -40, 71, -40, 71, -26, 57, -26)
"""
    )
    print(f"wrote {path}")


def write_ataque_zoro() -> None:
    folder = PERS / "zoro"
    script = "res://scripts/personajes/zoro/ataque.gd"
    path = folder / "ataque.tscn"
    path.write_text(
        f"""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="{script}" id="1"]

[node name="Ataque" type="Node2D"]
script = ExtResource("1")

[node name="ArcoExt" type="Line2D" parent="."]
width = 7.0
default_color = {color("#b4eed5")}
points = PackedVector2Array(12, -31, 62, -31)

[node name="ArcoInt" type="Line2D" parent="."]
width = 3.0
default_color = {color("#efffe0")}
points = PackedVector2Array(12, -31, 54, -31)
"""
    )
    print(f"wrote {path}")


def write_salto_luffy() -> None:
    folder = PERS / "luffy"
    script = "res://scripts/personajes/luffy/salto.gd"
    path = folder / "salto.tscn"
    path.write_text(
        f"""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="{script}" id="1"]

[node name="Salto" type="Node2D"]
script = ExtResource("1")

[node name="Muelle" type="Line2D" parent="."]
width = 5.0
default_color = {color("#efb786")}
points = PackedVector2Array(-6, -4, 0, -10, 6, -16, 0, -22, -4, -26, 0, -30)

[node name="Estela" type="Line2D" parent="."]
width = 4.0
default_color = Color(0.8392, 0.3059, 0.2510, 0.75)
points = PackedVector2Array(-10, 2, -4, 12, 4, 12, 10, 2)

[node name="Sombra" type="Polygon2D" parent="."]
color = Color(0.0980, 0.1569, 0.1765, 0.35)
polygon = PackedVector2Array(-8, 6, 8, 6, 5, 12, -5, 12)
"""
    )
    print(f"wrote {path}")


def write_salto_zoro() -> None:
    folder = PERS / "zoro"
    script = "res://scripts/personajes/zoro/salto.gd"
    path = folder / "salto.tscn"
    path.write_text(
        f"""[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="{script}" id="1"]

[node name="Salto" type="Node2D"]
script = ExtResource("1")

[node name="ArcoA" type="Line2D" parent="."]
width = 5.0
default_color = Color(0.7059, 0.9333, 0.8353, 0.9)
points = PackedVector2Array(-20, -8, 0, -28, 20, -8)

[node name="ArcoB" type="Line2D" parent="."]
width = 2.5
default_color = Color(0.9373, 1.0000, 0.8784, 0.85)
points = PackedVector2Array(-14, -6, 0, -20, 14, -6)

[node name="Racha" type="Line2D" parent="."]
width = 3.0
default_color = Color(0.4078, 0.4314, 0.7451, 0.55)
points = PackedVector2Array(-14, 10, -4, 18, 4, 18, 14, 10)
"""
    )
    print(f"wrote {path}")


RECT = "res://scripts/escenarios/piezas/rect_2d.tscn"
CIRC = "res://scripts/escenarios/piezas/circulo_2d.tscn"
LINEA = "res://scripts/escenarios/piezas/linea_2d.tscn"


def write_rect_objeto(name: str, w: float, h: float, col: str, extra_nodes: str = "") -> None:
    path = OBJS / f"{name}.tscn"
    path.write_text(
        f"""[gd_scene load_steps=2 format=3]

[ext_resource type="PackedScene" path="{RECT}" id="1"]

[node name="{name.capitalize()}" type="Node2D"]

[node name="Cuerpo" parent="." instance=ExtResource("1")]
size = Vector2({w}, {h})
color = {color(col)}
{extra_nodes}"""
    )
    print(f"wrote {path}")


def write_caja() -> None:
    path = OBJS / "caja.tscn"
    path.write_text(
        f"""[gd_scene load_steps=3 format=3]

[ext_resource type="PackedScene" path="{RECT}" id="1"]
[ext_resource type="PackedScene" path="{LINEA}" id="2"]

[node name="Caja" type="Node2D"]

[node name="Exterior" parent="." instance=ExtResource("1")]
size = Vector2(26, 24)
color = {color("#8b653f")}

[node name="Interior" parent="." instance=ExtResource("1")]
position = Vector2(3, 4)
size = Vector2(20, 16)
color = {color("#71543a")}

[node name="CruzA" parent="." instance=ExtResource("2")]
position = Vector2(3, 4)
to = Vector2(20, 16)
color = {color("#b08a50")}
width = 3.0

[node name="CruzB" parent="." instance=ExtResource("2")]
position = Vector2(23, 4)
to = Vector2(-20, 16)
color = {color("#b08a50")}
width = 3.0
"""
    )
    print(f"wrote {path}")


def write_anfora() -> None:
    path = OBJS / "anfora.tscn"
    path.write_text(
        f"""[gd_scene load_steps=3 format=3]

[ext_resource type="PackedScene" path="{RECT}" id="1"]
[ext_resource type="PackedScene" path="{CIRC}" id="2"]

[node name="Anfora" type="Node2D"]

[node name="Cuello" parent="." instance=ExtResource("1")]
position = Vector2(8, 0)
size = Vector2(10, 8)
color = {color("#7a5538")}

[node name="Boca" parent="." instance=ExtResource("1")]
position = Vector2(4, 6)
size = Vector2(18, 6)
color = {color("#8a6540")}

[node name="Cuerpo" parent="." instance=ExtResource("1")]
position = Vector2(0, 12)
size = Vector2(26, 16)
color = {color("#9a7450")}

[node name="Bola" parent="." instance=ExtResource("2")]
position = Vector2(13, 12)
radius = 10.0
color = {color("#9a7450")}
"""
    )
    print(f"wrote {path}")


def write_plataforma() -> None:
    """Una plataforma flotante editable (ancho por defecto 180)."""
    path = OBJS / "plataforma.tscn"
    path.write_text(
        f"""[gd_scene load_steps=2 format=3]

[ext_resource type="PackedScene" path="{RECT}" id="1"]

[node name="Plataforma" type="Node2D"]

[node name="Top" parent="." instance=ExtResource("1")]
position = Vector2(-3, 0)
size = Vector2(186, 7)
color = {color("#cda665")}

[node name="Body" parent="." instance=ExtResource("1")]
position = Vector2(0, 7)
size = Vector2(180, 11)
color = {color("#6e5039")}

[node name="Shadow" parent="." instance=ExtResource("1")]
position = Vector2(0, 16)
size = Vector2(180, 3)
color = {color("#343d35")}

[node name="PostL" parent="." instance=ExtResource("1")]
position = Vector2(12, 18)
size = Vector2(5, 11)
color = {color("#4b4535")}

[node name="PostR" parent="." instance=ExtResource("1")]
position = Vector2(163, 18)
size = Vector2(5, 11)
color = {color("#4b4535")}
"""
    )
    print(f"wrote {path}")


def write_nube() -> None:
    path = OBJS / "nube.tscn"
    path.write_text(
        f"""[gd_scene load_steps=2 format=3]

[ext_resource type="PackedScene" path="{RECT}" id="1"]

[node name="Nube" type="Node2D"]

[node name="A" parent="." instance=ExtResource("1")]
position = Vector2(0, 9)
size = Vector2(75, 12)
color = {color("#6a9292")}

[node name="B" parent="." instance=ExtResource("1")]
position = Vector2(10, 2)
size = Vector2(47, 10)
color = {color("#6a9292")}

[node name="C" parent="." instance=ExtResource("1")]
position = Vector2(24, -6)
size = Vector2(19, 11)
color = {color("#6a9292")}

[node name="D" parent="." instance=ExtResource("1")]
position = Vector2(-9, 15)
size = Vector2(94, 5)
color = {color("#6a9292")}
"""
    )
    print(f"wrote {path}")


def write_import(png: Path) -> None:
    """Stub .import so headless export finds the texture; Godot will refresh UIDs."""
    imp = png.with_suffix(".png.import")
    if imp.exists():
        return
    imp.write_text(
        f"""[remap]

importer="texture"
type="CompressedTexture2D"
uid="uid://gen_{png.stem}_{png.parent.name}"
path="res://.godot/imported/{png.name}-{png.parent.name}.ctex"

[deps]

source_file="res://scripts/personajes/{png.parent.name}/{png.name}"

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_as_srgb=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""
    )


def main() -> None:
    OBJS.mkdir(parents=True, exist_ok=True)
    palette = parse_palette()
    write_ataque_luffy()
    write_ataque_zoro()
    write_salto_luffy()
    write_salto_zoro()
    for name, normal, special in (
        ("luffy", 60.0, 110.0),
        ("zoro", 50.0, 85.0),
    ):
        w, h = sprite_to_png(name, palette)
        write_import(PERS / name / "sprite.png")
        write_personaje_scene(name, w, h, normal, special)
    write_caja()
    write_anfora()
    write_plataforma()
    write_nube()


if __name__ == "__main__":
    main()
