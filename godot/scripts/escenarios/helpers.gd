extends RefCounted
## Helpers de dibujo low-res (menú / mar).
## Las plataformas de combate viven en cada escena.tscn y deben coincidir
## con server/partida/Simulacion.php PLATAFORMAS: [230,285,180], [550,285,180], [395,205,170].

## Cubiertas flotantes de referencia (misma colisión que la sim PHP).
const FLOATING := [[230, 285, 180], [550, 285, 180], [395, 205, 170]]
const MAIN_DECK_Y := 385


static func rectangulo(c: Node2D, x: float, y: float, w: float, h: float, color: String) -> void:
	c.draw_rect(Rect2(x, y, w, h), Color(color))


static func poli(c: Node2D, pts: PackedVector2Array, color: String) -> void:
	c.draw_colored_polygon(pts, Color(color))


static func circulo(c: Node2D, x: float, y: float, r: float, color: String) -> void:
	c.draw_circle(Vector2(x, y), r, Color(color))


## Cielo en bandas horizontales interpolando top → bottom.
static func degradado_cielo(c: Node2D, top: Color, bottom: Color, bands: int = 54) -> void:
	for i in range(bands):
		var blend: float = float(i) / float(bands)
		c.draw_rect(Rect2(0, i * 10, 960, 11), top.lerp(bottom, blend))


static func nube(c: Node2D, x: float, y: float, scale_by: float, color: String) -> void:
	c.draw_set_transform(Vector2(x, y), 0, Vector2.ONE * scale_by)
	rectangulo(c, 0, 9, 75, 12, color)
	rectangulo(c, 10, 2, 47, 10, color)
	rectangulo(c, 24, -6, 19, 11, color)
	rectangulo(c, -9, 15, 94, 5, color)
	c.draw_set_transform(Vector2.ZERO)


static func nubes_derivando(c: Node2D, t: float, color: String, count: int = 8, speed: float = 2.0) -> void:
	for i in range(count):
		var x: float = fmod(i * 147.0 + t * speed, 1190.0) - 110.0
		nube(c, x, 65 + (i % 3) * 38, 0.7 + (i % 3) * 0.3, color)


## Thousand Sunny reducido: misma estructura que escena.tscn (casco, listones, vela, calavera).
## Coords locales = escena con origen en (125, 386) = línea de flotación.
static func barco_sunny(c: Node2D, at: Vector2, scale_by: float, mirar: float = 1.0) -> void:
	c.draw_set_transform(at, 0, Vector2(mirar * scale_by, scale_by))
	c.draw_line(Vector2(355, -270), Vector2(62, -5), Color("#526a6a"), 2.0)
	c.draw_line(Vector2(355, -270), Vector2(648, -5), Color("#526a6a"), 2.0)
	poli(c, PackedVector2Array([
		Vector2(0, 0), Vector2(710, 0), Vector2(670, 63), Vector2(614, 88), Vector2(100, 88), Vector2(42, 62),
	]), "#283838")
	poli(c, PackedVector2Array([
		Vector2(28, 7), Vector2(684, 7), Vector2(654, 52), Vector2(599, 76), Vector2(109, 76), Vector2(60, 52),
	]), "#5b4134")
	rectangulo(c, 42, 12, 627, 5, "#c39150")
	for i in range(5):
		rectangulo(c, 67 + i * 8, 20 + i * 10, 575 - i * 16, 3, "#7b5840")
	for px in [140, 246, 352, 458, 564]:
		circulo(c, px, 44, 13, "#b2884e")
		circulo(c, px, 44, 8, "#223d43")
		rectangulo(c, px - 4, 39, 4, 4, "#4c7a7d")
	rectangulo(c, 33, -1, 644, 4, "#d4b878")
	rectangulo(c, 349, -289, 10, 289, "#4d3e33")
	rectangulo(c, 359, -286, 4, 286, "#977144")
	poli(c, PackedVector2Array([
		Vector2(315, -260), Vector2(399, -260), Vector2(424, -199), Vector2(291, -199),
	]), "#d4c6a0")
	rectangulo(c, 308, -259, 97, 4, "#e1d3b0")
	rectangulo(c, 322, -238, 67, 5, "#b6a883")
	circulo(c, 356, -227, 11, "#465a56")
	rectangulo(c, 348, -227, 5, 4, "#d4c6a0")
	rectangulo(c, 360, -227, 5, 4, "#d4c6a0")
	rectangulo(c, 351, -217, 10, 4, "#465a56")
	c.draw_line(Vector2(340, -210), Vector2(372, -239), Color("#465a56"), 3.0)
	c.draw_line(Vector2(340, -239), Vector2(372, -210), Color("#465a56"), 3.0)
	poli(c, PackedVector2Array([
		Vector2(363, -289), Vector2(412, -285), Vector2(363, -272),
	]), "#c65342")
	c.draw_set_transform(Vector2.ZERO)


## Alabasta: plaza/casco + columnas + banderas (como escena.tscn).
static func barco_alabasta(c: Node2D, at: Vector2, scale_by: float, mirar: float = 1.0) -> void:
	c.draw_set_transform(at, 0, Vector2(mirar * scale_by, scale_by))
	poli(c, PackedVector2Array([
		Vector2(0, 0), Vector2(700, 0), Vector2(670, 69), Vector2(600, 92), Vector2(100, 92), Vector2(30, 64),
	]), "#8f7350")
	poli(c, PackedVector2Array([
		Vector2(25, 7), Vector2(675, 7), Vector2(645, 56), Vector2(590, 76), Vector2(110, 76), Vector2(55, 54),
	]), "#a8885c")
	for i in range(4):
		rectangulo(c, 50 + i * 10, 24 + i * 12, 560 - i * 20, 3, "#7a6244")
	rectangulo(c, 28, -1, 644, 4, "#e8d09a")
	rectangulo(c, 70, -186, 28, 186, "#9a7a55")
	rectangulo(c, 64, -191, 40, 12, "#b09068")
	rectangulo(c, 76, -156, 16, 10, "#6e5538")
	rectangulo(c, 76, -106, 16, 10, "#6e5538")
	rectangulo(c, 610, -186, 28, 186, "#9a7a55")
	rectangulo(c, 604, -191, 40, 12, "#b09068")
	rectangulo(c, 616, -156, 16, 10, "#6e5538")
	rectangulo(c, 616, -106, 16, 10, "#6e5538")
	poli(c, PackedVector2Array([
		Vector2(94, -181), Vector2(135, -168), Vector2(94, -154),
	]), "#c45a48")
	poli(c, PackedVector2Array([
		Vector2(634, -181), Vector2(675, -168), Vector2(634, -154),
	]), "#c45a48")
	c.draw_set_transform(Vector2.ZERO)


## Skypiea: isla-nube + lianas + orbes (como escena.tscn).
static func barco_skypiea(c: Node2D, at: Vector2, scale_by: float, mirar: float = 1.0) -> void:
	c.draw_set_transform(at, 0, Vector2(mirar * scale_by, scale_by))
	rectangulo(c, 40, 4, 640, 10, "#90a8b8")
	rectangulo(c, 90, 10, 540, 8, "#a8c0d0")
	rectangulo(c, 160, 16, 400, 6, "#90a8b8")
	poli(c, PackedVector2Array([
		Vector2(0, 0), Vector2(720, 0), Vector2(690, 62), Vector2(600, 86), Vector2(120, 86), Vector2(30, 59),
	]), "#a8c0d0")
	poli(c, PackedVector2Array([
		Vector2(30, 7), Vector2(690, 7), Vector2(665, 52), Vector2(595, 72), Vector2(125, 72), Vector2(55, 50),
	]), "#c8dced")
	for i in range(4):
		rectangulo(c, 55 + i * 8, 22 + i * 10, 570 - i * 16, 3, "#90a8b8")
	rectangulo(c, 38, -1, 644, 4, "#e8f0f8")
	for i in range(8):
		var ly: float = -86 - i * 22
		rectangulo(c, 140, ly, 5, 20, "#5a8a68")
		rectangulo(c, 580, ly, 5, 20, "#5a8a68")
		if i % 2 == 0:
			rectangulo(c, 145, ly + 6, 12, 4, "#6a9a78")
			rectangulo(c, 585, ly + 6, 12, 4, "#6a9a78")
	for i in range(5):
		var ox: float = 260.0 + i * 40.0
		circulo(c, ox, -211, 6, "#e8d878")
		circulo(c, ox, -211, 3, "#f8f0b0")
	c.draw_set_transform(Vector2.ZERO)


## Flota de fondo del menú: los tres escenarios a distintas alturas/velocidades.
## Casco de escena ~710 px → scale ~0.16–0.28 para leerse en el mar del menú.
static func barcos_escenario(c: Node2D, t: float) -> void:
	var x0: float = fmod(t * 14.0 + 40.0, 1180.0) - 140.0
	barco_sunny(c, Vector2(x0, 318), 0.16)
	var x1: float = 1100.0 - fmod(t * 26.0 + 80.0, 1200.0)
	barco_alabasta(c, Vector2(x1, 372), 0.22, -1.0)
	var x2: float = fmod(t * 40.0 + 800.0, 1300.0) - 180.0
	barco_skypiea(c, Vector2(x2, 445), 0.28)


## Plataformas flotantes con colores del escenario.
static func plataformas_flotantes(c: Node2D, top: String, body: String, shadow: String, plank: String, post: String) -> void:
	for p in FLOATING:
		rectangulo(c, p[0] - 3, p[1], p[2] + 6, 7, top)
		rectangulo(c, p[0], p[1] + 7, p[2], 11, body)
		rectangulo(c, p[0], p[1] + 16, p[2], 3, shadow)
		for x in range(p[0] + 8, p[0] + p[2], 22):
			rectangulo(c, x, p[1] + 8, 2, 6, plank)
		rectangulo(c, p[0] + 12, p[1] + 18, 5, 11, post)
		rectangulo(c, p[0] + p[2] - 17, p[1] + 18, 5, 11, post)


## Cubierta / suelo principal de combate (barandilla + tablones).
static func cubierta_principal(
	c: Node2D,
	rail: String,
	rail_top: String,
	deck_light: String,
	deck_dark: String,
	seam: String
) -> void:
	for x in range(178, 801, 45):
		rectangulo(c, x, 359, 5, 26, rail)
	rectangulo(c, 176, 358, 628, 4, rail_top)
	rectangulo(c, 158, MAIN_DECK_Y, 644, 6, deck_light)
	rectangulo(c, 158, MAIN_DECK_Y + 6, 644, 6, deck_dark)
	for x in range(162, 801, 22):
		rectangulo(c, x, MAIN_DECK_Y + 1, 1, 5, seam)
