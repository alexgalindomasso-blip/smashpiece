#!/usr/bin/env python3
"""Genera escena.tscn editables a partir de la geometría de los escenarios."""
from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "godot/scripts/escenarios"
RECT = "res://scripts/escenarios/piezas/rect_2d.tscn"
CIRC = "res://scripts/escenarios/piezas/circulo_2d.tscn"
CIELO = "res://scripts/escenarios/piezas/cielo_gradiente.tscn"
LINEA = "res://scripts/escenarios/piezas/linea_2d.tscn"
FLOATING = [[230, 285, 180], [550, 285, 180], [395, 205, 170]]


def color(hex_or_color: str) -> str:
    h = hex_or_color.lstrip("#")
    if len(h) == 6:
        r, g, b = int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255
        return f"Color({r:.4f}, {g:.4f}, {b:.4f}, 1)"
    if len(h) == 8:
        r, g, b, a = (
            int(h[0:2], 16) / 255,
            int(h[2:4], 16) / 255,
            int(h[4:6], 16) / 255,
            int(h[6:8], 16) / 255,
        )
        return f"Color({r:.4f}, {g:.4f}, {b:.4f}, {a:.4f})"
    raise ValueError(hex_or_color)


def poly(points: list[tuple[float, float]]) -> str:
    parts = ", ".join(f"{x}, {y}" for x, y in points)
    return f"PackedVector2Array({parts})"


class Scene:
    def __init__(self, anim_path: str):
        self.anim_path = anim_path
        self.ext: dict[str, tuple[str, str]] = {}  # path -> (type, id)
        self.nodes: list[str] = []
        self._n = 0
        self._res("Script", anim_path)
        self._res("PackedScene", RECT)
        self._res("PackedScene", CIRC)
        self._res("PackedScene", CIELO)
        self._res("PackedScene", LINEA)

    def _res(self, kind: str, path: str) -> str:
        if path not in self.ext:
            self._n += 1
            self.ext[path] = (kind, str(self._n))
        return self.ext[path][1]

    def add_node(self, lines: list[str]) -> None:
        self.nodes.append("\n".join(lines))

    def group(self, name: str, parent: str = ".") -> None:
        self.add_node([f'[node name="{name}" type="Node2D" parent="{parent}"]'])

    def rect(self, name: str, parent: str, x: float, y: float, w: float, h: float, col: str) -> None:
        sid = self._res("PackedScene", RECT)
        self.add_node(
            [
                f'[node name="{name}" parent="{parent}" instance=ExtResource("{sid}")]',
                f"position = Vector2({x}, {y})",
                f"size = Vector2({w}, {h})",
                f"color = {color(col)}",
            ]
        )

    def circ(self, name: str, parent: str, x: float, y: float, radius: float, col: str) -> None:
        sid = self._res("PackedScene", CIRC)
        self.add_node(
            [
                f'[node name="{name}" parent="{parent}" instance=ExtResource("{sid}")]',
                f"position = Vector2({x}, {y})",
                f"radius = {radius}",
                f"color = {color(col)}",
            ]
        )

    def cielo(self, parent: str, top: str, bottom: str) -> None:
        sid = self._res("PackedScene", CIELO)
        self.add_node(
            [
                f'[node name="Cielo" parent="{parent}" instance=ExtResource("{sid}")]',
                f"top_color = {color(top)}",
                f"bottom_color = {color(bottom)}",
            ]
        )

    def polygon(self, name: str, parent: str, points: list[tuple[float, float]], col: str) -> None:
        self.add_node(
            [
                f'[node name="{name}" type="Polygon2D" parent="{parent}"]',
                f"color = {color(col)}",
                f"polygon = {poly(points)}",
            ]
        )

    def line(self, name: str, parent: str, x: float, y: float, tx: float, ty: float, col: str, width: float = 2.0) -> None:
        sid = self._res("PackedScene", LINEA)
        self.add_node(
            [
                f'[node name="{name}" parent="{parent}" instance=ExtResource("{sid}")]',
                f"position = Vector2({x}, {y})",
                f"to = Vector2({tx}, {ty})",
                f"color = {color(col)}",
                f"width = {width}",
            ]
        )

    def platforms(self, parent: str, top: str, body: str, shadow: str, plank: str, post: str) -> None:
        self.group("Plataformas", parent)
        # No desalinear: deben coincidir con server/partida/Simulacion.php PLATAFORMAS
        for i, (x, y, w) in enumerate(FLOATING):
            base = f"Plataformas/P{i}"
            self.group(f"P{i}", "Plataformas")
            self.rect("Top", base, x - 3, y, w + 6, 7, top)
            self.rect("Body", base, x, y + 7, w, 11, body)
            self.rect("Shadow", base, x, y + 16, w, 3, shadow)
            for j, px in enumerate(range(x + 8, x + w, 22)):
                self.rect(f"Plank{j}", base, px, y + 8, 2, 6, plank)
            self.rect("PostL", base, x + 12, y + 18, 5, 11, post)
            self.rect("PostR", base, x + w - 17, y + 18, 5, 11, post)

    def main_deck(self, parent: str, rail: str, rail_top: str, deck_light: str, deck_dark: str, seam: str) -> None:
        self.group("Cubierta", parent)
        for i, x in enumerate(range(178, 801, 45)):
            self.rect(f"Rail{i}", "Cubierta", x, 359, 5, 26, rail)
        self.rect("RailTop", "Cubierta", 176, 358, 628, 4, rail_top)
        self.rect("DeckLight", "Cubierta", 158, 385, 644, 6, deck_light)
        self.rect("DeckDark", "Cubierta", 158, 391, 644, 6, deck_dark)
        for i, x in enumerate(range(162, 801, 22)):
            self.rect(f"Seam{i}", "Cubierta", x, 386, 1, 5, seam)

    def dump(self, path: Path) -> None:
        lines = [f"[gd_scene load_steps={len(self.ext) + 1} format=3]\n"]
        for pth, (kind, eid) in self.ext.items():
            lines.append(f'[ext_resource type="{kind}" path="{pth}" id="{eid}"]\n')
        lines.append("")
        anim_id = self.ext[self.anim_path][1]
        lines.append('[node name="Escenario" type="Node2D"]')
        lines.append(f'script = ExtResource("{anim_id}")')
        lines.append("")
        for block in self.nodes:
            lines.append(block)
            lines.append("")
        path.write_text("\n".join(lines) + "\n")
        print(f"wrote {path}")


def cloud_shape(s: Scene, name: str, parent: str, x: float, y: float, scale: float, col: str) -> None:
    s.group(name, parent)
    base = f"{parent}/{name}"
    # Forma de nube a partir de rects (como helpers.cloud)
    s.rect("A", base, 0 * scale, 9 * scale, 75 * scale, 12 * scale, col)
    s.rect("B", base, 10 * scale, 2 * scale, 47 * scale, 10 * scale, col)
    s.rect("C", base, 24 * scale, -6 * scale, 19 * scale, 11 * scale, col)
    s.rect("D", base, -9 * scale, 15 * scale, 94 * scale, 5 * scale, col)
    # position on group
    # Fix: set position on group node - need to patch. Simpler: bake x,y into rects.
    # Recreate with absolute positions instead.


def add_cloud(s: Scene, name: str, parent: str, x: float, y: float, scale: float, col: str) -> None:
    s.group(name, parent)
    base = f"{parent}/{name}"
    # Move group via a position line — append after group by re-adding... 
    # Hack: include position in the last group by writing manually
    s.nodes[-1] += f"\nposition = Vector2({x}, {y})"
    s.rect("A", base, 0, 9 * scale, 75 * scale, 12 * scale, col)
    s.rect("B", base, 10 * scale, 2 * scale, 47 * scale, 10 * scale, col)
    s.rect("C", base, 24 * scale, -6 * scale, 19 * scale, 11 * scale, col)
    s.rect("D", base, -9 * scale, 15 * scale, 94 * scale, 5 * scale, col)


def build_sunny() -> None:
    anim = "res://scripts/escenarios/thousand_sunny/anim.gd"
    s = Scene(anim)
    s.cielo(".", "#183749", "#6a8e89")
    s.group("Fondo")
    s.circ("Sol", "Fondo", 716, 155, 69, "#c6bd8b")
    s.rect("Bruma0", "Fondo", 646, 171, 140, 5, "#708f88")
    s.rect("Bruma1", "Fondo", 653, 185, 126, 6, "#708f88")
    s.rect("Bruma2", "Fondo", 663, 200, 106, 5, "#708f88")
    s.group("Nubes")
    for i in range(8):
        x = i * 147.0 - 110.0
        y = 65 + (i % 3) * 38
        sc = 0.7 + (i % 3) * 0.3
        add_cloud(s, f"Nube{i}", "Nubes", x, y, sc, "#6a9292")
    s.polygon(
        "IslaIzq",
        "Fondo",
        [(0, 316), (0, 259), (35, 259), (35, 236), (58, 236), (58, 252), (89, 252), (89, 277), (122, 277), (122, 316)],
        "#355e67",
    )
    s.polygon(
        "IslaDer",
        "Fondo",
        [(770, 315), (790, 287), (826, 287), (826, 253), (844, 253), (844, 228), (852, 228), (852, 251), (870, 251), (870, 285), (930, 285), (960, 314)],
        "#345e66",
    )
    s.rect("MastTiny", "Fondo", 106, 283, 2, 32, "#8caaa0")
    s.polygon("VelaTiny", "Fondo", [(104, 285), (104, 308), (79, 308)], "#9bb4a4")
    s.rect("BarcoTiny", "Fondo", 82, 315, 45, 4, "#294b58")
    s.group("Mar")
    s.rect("Agua", "Mar", 0, 316, 960, 224, "#285966")
    s.rect("Horizonte", "Mar", 0, 318, 960, 2, "#73948a")
    s.group("Oleaje", "Mar")
    for i in range(40):
        y = 326 + (i * 17) % 218
        x = (i * 73) % 1030 - 30
        w = 9 + (i % 5) * 8
        col = "#376d76" if i % 2 == 0 else "#447d82"
        s.rect(f"Ola{i}", "Mar/Oleaje", x, y, w, 2, col)
    s.group("Estructura")
    s.polygon(
        "Casco",
        "Estructura",
        [(125, 386), (835, 386), (795, 449), (739, 474), (225, 474), (167, 448)],
        "#283838",
    )
    s.polygon(
        "CascoInt",
        "Estructura",
        [(153, 393), (809, 393), (779, 438), (724, 462), (234, 462), (185, 438)],
        "#5b4134",
    )
    for i in range(5):
        s.rect(f"Liston{i}", "Estructura", 192 + i * 8, 406 + i * 10, 575 - i * 16, 3, "#7b5840")
    s.rect("Dorado", "Estructura", 167, 398, 627, 5, "#c39150")
    for i, x in enumerate([265, 371, 477, 583, 689]):
        s.circ(f"PortaExt{i}", "Estructura", x, 430, 13, "#b2884e")
        s.circ(f"PortaInt{i}", "Estructura", x, 430, 8, "#223d43")
        s.rect(f"PortaWin{i}", "Estructura", x - 4, 425, 4, 4, "#4c7a7d")
    s.rect("MastilOscuro", "Estructura", 474, 97, 10, 289, "#4d3e33")
    s.rect("MastilClaro", "Estructura", 484, 100, 4, 286, "#977144")
    s.line("JarciaL", "Estructura", 480, 116, 187 - 480, 381 - 116, "#52696a", 2)
    s.line("JarciaR", "Estructura", 480, 116, 773 - 480, 381 - 116, "#52696a", 2)
    s.polygon("Vela", "Estructura", [(440, 126), (524, 126), (549, 187), (416, 187)], "#d4c6a0")
    s.rect("VelaTop", "Estructura", 433, 127, 97, 4, "#e1d3b0")
    s.rect("VelaBand", "Estructura", 447, 148, 67, 5, "#b6a883")
    s.circ("Calavera", "Estructura", 481, 159, 11, "#465a56")
    s.rect("OjoL", "Estructura", 473, 159, 5, 4, "#d4c6a0")
    s.rect("OjoR", "Estructura", 485, 159, 5, 4, "#d4c6a0")
    s.rect("Mandibula", "Estructura", 476, 169, 10, 4, "#465a56")
    s.line("CruzA", "Estructura", 465, 176, 32, -29, "#465a56", 3)
    s.line("CruzB", "Estructura", 465, 147, 32, 29, "#465a56", 3)
    s.group("Banderin", "Estructura")
    s.nodes[-1] += "\nposition = Vector2(488, 97)"
    s.polygon("Tela", "Estructura/Banderin", [(0, 0), (49, 4), (0, 17)], "#c65342")
    s.platforms(".", "#cda665", "#6e5039", "#343d35", "#947043", "#4b4535")
    s.main_deck(".", "#8e724b", "#bb975e", "#edc17a", "#6f5139", "#9f774b")
    s.group("Decoracion")
    for i, x in enumerate([183, 748]):
        s.rect(f"Caja{i}", "Decoracion", x, 360, 26, 24, "#8b653f")
        s.rect(f"CajaIn{i}", "Decoracion", x + 3, 364, 20, 16, "#71543a")
        s.line(f"CruzCajaA{i}", "Decoracion", x + 3, 364, 20, 16, "#b08a50", 3)
        s.line(f"CruzCajaB{i}", "Decoracion", x + 23, 364, -20, 16, "#b08a50", 3)
    s.group("Espuma")
    for i in range(14):
        x = (i * 79) % 1000
        y = 489 + (i * 13) % 43
        s.rect(f"Spray{i}a", "Espuma", x, y, 22, 2, "#53878a")
        s.rect(f"Spray{i}b", "Espuma", x + 6, y + 3, 7, 2, "#3b707a")
    s.dump(ROOT / "thousand_sunny/escena.tscn")


def build_alabasta() -> None:
    anim = "res://scripts/escenarios/alabasta/anim.gd"
    s = Scene(anim)
    s.cielo(".", "#2a5578", "#d4b07a")
    s.group("Fondo")
    s.circ("SolExt", "Fondo", 780, 110, 58, "#f0d89a")
    s.circ("SolInt", "Fondo", 780, 110, 42, "#e8c46a")
    s.group("Calor", "Fondo")
    for i in range(5):
        s.rect(f"Banda{i}", "Fondo/Calor", 620 + i * 18, 150 + i * 14, 200 - i * 24, 3, "#c9a36e")
    s.rect("Palacio", "Fondo", 70, 210, 120, 106, "#8a6a4a")
    s.rect("TorreL", "Fondo", 90, 180, 30, 40, "#7a5a3e")
    s.rect("TorreR", "Fondo", 140, 165, 26, 55, "#7a5a3e")
    s.polygon("TechoL", "Fondo", [(85, 180), (105, 155), (125, 180)], "#6d5138")
    s.polygon("TechoR", "Fondo", [(135, 165), (153, 138), (171, 165)], "#6d5138")
    s.rect("VentanaL", "Fondo", 100, 240, 18, 28, "#5c4432")
    s.rect("VentanaR", "Fondo", 145, 250, 14, 22, "#5c4432")
    s.polygon(
        "DunaL",
        "Fondo",
        [(0, 316), (0, 268), (90, 248), (180, 275), (280, 255), (400, 290), (400, 316)],
        "#c4a06a",
    )
    s.polygon(
        "DunaR",
        "Fondo",
        [(520, 316), (560, 270), (680, 245), (780, 268), (880, 250), (960, 280), (960, 316)],
        "#b8905c",
    )
    s.group("Arena")
    s.rect("Suelo", "Arena", 0, 316, 960, 224, "#c9a66f")
    s.rect("Borde", "Arena", 0, 318, 960, 2, "#dfc08a")
    s.group("Oleaje", "Arena")
    for i in range(30):
        y = 330 + (i * 19) % 200
        x = (i * 67) % 1040 - 40
        w = 14 + (i % 4) * 10
        col = "#b8935f" if i % 2 == 0 else "#d4b47e"
        s.rect(f"ArenaLinea{i}", "Arena/Oleaje", x, y, w, 2, col)
    s.group("Estructura")
    s.polygon(
        "Plaza",
        "Estructura",
        [(130, 386), (830, 386), (800, 455), (730, 478), (230, 478), (160, 450)],
        "#8f7350",
    )
    s.polygon(
        "PlazaInt",
        "Estructura",
        [(155, 393), (805, 393), (775, 442), (720, 462), (240, 462), (185, 440)],
        "#a8885c",
    )
    for i in range(4):
        s.rect(f"Piedra{i}", "Estructura", 200 + i * 10, 410 + i * 12, 560 - i * 20, 3, "#7a6244")
    for i, x in enumerate([200, 740]):
        s.rect(f"Columna{i}", "Estructura", x, 200, 28, 186, "#9a7a55")
        s.rect(f"Capitel{i}", "Estructura", x - 6, 195, 40, 12, "#b09068")
        s.rect(f"HuecoA{i}", "Estructura", x + 6, 230, 16, 10, "#6e5538")
        s.rect(f"HuecoB{i}", "Estructura", x + 6, 280, 16, 10, "#6e5538")
    s.group("Banderas", "Estructura")
    for i, x in enumerate([210, 750]):
        s.group(f"Bandera{i}", "Estructura/Banderas")
        s.nodes[-1] += f"\nposition = Vector2({x + 14}, 205)"
        s.polygon(f"Tela", f"Estructura/Banderas/Bandera{i}", [(0, 0), (41, 13), (0, 27)], "#c45a48")
    s.platforms(".", "#e0c488", "#9a7a52", "#5c4a32", "#b89860", "#6e5a3c")
    s.main_deck(".", "#a88858", "#c8a870", "#e8d09a", "#8a6e48", "#b89868")
    s.group("Decoracion")
    for i, x in enumerate([190, 755]):
        s.rect(f"AnforaTop{i}", "Decoracion", x + 4, 368, 18, 6, "#8a6540")
        s.rect(f"AnforaBody{i}", "Decoracion", x, 374, 26, 16, "#9a7450")
        s.circ(f"AnforaBall{i}", "Decoracion", x + 13, 374, 10, "#9a7450")
        s.rect(f"AnforaNeck{i}", "Decoracion", x + 8, 362, 10, 8, "#7a5538")
    s.group("Espuma")
    for i in range(16):
        x = (i * 61) % 980
        y = 470 + (i * 17) % 55
        s.rect(f"Mota{i}", "Espuma", x, y, 3 + i % 3, 2, "#e8d4a8")
    s.dump(ROOT / "alabasta/escena.tscn")


def build_skypiea() -> None:
    anim = "res://scripts/escenarios/skypiea/anim.gd"
    s = Scene(anim)
    s.cielo(".", "#1e3a6e", "#8eb8d8")
    s.group("Fondo")
    s.circ("SolExt", "Fondo", 200, 120, 64, "#dce6f0")
    s.circ("SolInt", "Fondo", 200, 120, 48, "#f0f4f8")
    s.group("Nubes")
    for i in range(7):
        x = i * 147.0 - 110.0
        y = 65 + (i % 3) * 38
        sc = 0.7 + (i % 3) * 0.3
        add_cloud(s, f"Nube{i}", "Nubes", x, y, sc, "#b8d0e0")
    for i, col in enumerate([[40, 190, 70], [860, 175, 80]]):
        x, y, w = col
        s.rect(f"Pilar{i}", "Fondo", x, y, w, 316 - y, "#9eb8c8")
        s.rect(f"PilarTop{i}", "Fondo", x + 10, y - 25, w - 20, 30, "#c8dce8")
        s.rect(f"PilarWinA{i}", "Fondo", x + 22, y + 40, 18, 22, "#7a98b0")
        s.rect(f"PilarWinB{i}", "Fondo", x + 40, y + 70, 14, 18, "#7a98b0")
    s.rect("Santuario", "Fondo", 420, 230, 120, 86, "#c4a858")
    s.rect("SantuarioTop", "Fondo", 440, 200, 80, 36, "#d4bc68")
    s.polygon("Techo", "Fondo", [(430, 200), (480, 165), (530, 200)], "#e0cc78")
    s.rect("Puerta", "Fondo", 465, 245, 30, 40, "#8a7040")
    s.rect("DialL", "Fondo", 448, 215, 12, 12, "#6a90b0")
    s.rect("DialR", "Fondo", 500, 215, 12, 12, "#6a90b0")
    s.group("Mar")
    s.rect("Blanco", "Mar", 0, 316, 960, 224, "#d8e8f0")
    s.rect("Borde", "Mar", 0, 318, 960, 2, "#f0f8fc")
    s.group("Oleaje", "Mar")
    for i in range(20):
        y = 328 + (i * 21) % 190
        x = (i * 89) % 1100 - 50
        tone = "#c8dce8" if i % 2 == 0 else "#e8f4f8"
        sc = 0.35 + (i % 3) * 0.12
        add_cloud(s, f"NubeMar{i}", "Mar/Oleaje", x, y, sc, tone)
    s.group("Estructura")
    s.polygon(
        "Isla",
        "Estructura",
        [(120, 386), (840, 386), (810, 448), (720, 472), (240, 472), (150, 445)],
        "#a8c0d0",
    )
    s.polygon(
        "IslaInt",
        "Estructura",
        [(150, 393), (810, 393), (785, 438), (715, 458), (245, 458), (175, 436)],
        "#c8dce8",
    )
    for i in range(4):
        s.rect(f"Capa{i}", "Estructura", 195 + i * 8, 408 + i * 10, 570 - i * 16, 3, "#90a8b8")
    s.group("Lianas", "Estructura")
    for vi, vine_x in enumerate([260, 700]):
        for i in range(8):
            vy = 300 - i * 22
            s.rect(f"Liana{vi}_{i}", "Estructura/Lianas", vine_x, vy, 5, 20, "#5a8a68")
            if i % 2 == 0:
                s.rect(f"Hoja{vi}_{i}", "Estructura/Lianas", vine_x + 5, vy + 6, 12, 4, "#6a9a78")
    s.group("Orbes", "Estructura")
    for i in range(5):
        s.circ(f"OrbeExt{i}", "Estructura/Orbes", 380 + i * 40, 175, 6, "#e8d878")
        s.circ(f"OrbeInt{i}", "Estructura/Orbes", 380 + i * 40, 175, 3, "#f8f0b0")
    s.platforms(".", "#e8f0f8", "#90a8b8", "#607888", "#b8d0e0", "#708898")
    s.main_deck(".", "#b8d0e0", "#e0ecf4", "#f0f8fc", "#98b0c0", "#c8dce8")
    s.group("Decoracion")
    for i, x in enumerate([185, 750]):
        s.circ(f"NubeA{i}", "Decoracion", x + 12, 378, 16, "#e8f4f8")
        s.circ(f"NubeB{i}", "Decoracion", x + 2, 382, 10, "#d0e4f0")
        s.circ(f"NubeC{i}", "Decoracion", x + 22, 382, 10, "#d0e4f0")
    s.group("Espuma")
    for i in range(18):
        x = (i * 53) % 960
        y = 60 + (i * 29) % 240
        col = "#f8fcff" if i % 3 else "#e8d878"
        s.rect(f"Chispa{i}", "Espuma", x, y, 2, 2, col)
    s.dump(ROOT / "skypiea/escena.tscn")


if __name__ == "__main__":
    build_sunny()
    build_alabasta()
    build_skypiea()
