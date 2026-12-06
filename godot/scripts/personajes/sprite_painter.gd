extends RefCounted
## Pinta un sprite definido por filas de caracteres.
## Aplica orientación, balanceo vertical y balanceo de piernas al caminar.

const PIXEL_SIZE := 2.0
const SPRITE_WIDTH := 24
## Desplazamiento del origen del sprite respecto a los pies del luchador.
const ORIGIN_OFFSET := Vector2(-24, -58)

const Palette = preload("res://scripts/personajes/palette.gd")


static func pintar(
	canvas: Node2D,
	rows: Array,
	at: Vector2,
	facing: int,
	time: float,
	moving: bool,
	alpha: float = 1.0
) -> void:
	var bob := _balanceo(time, moving)
	var origin := at + ORIGIN_OFFSET + Vector2(0, bob)

	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			var key := row[x]
			if key == ".":
				continue

			var px := x if facing == 1 else (SPRITE_WIDTH - 1) - x
			var walk_shift := _balanceo_pierna(time, moving, y, x)
			var pos := origin + Vector2(px * PIXEL_SIZE + walk_shift, y * PIXEL_SIZE)
			canvas.draw_rect(Rect2(pos, Vector2(PIXEL_SIZE, PIXEL_SIZE)), Palette.color(key, alpha))


## Balanceo suave en reposo; más marcado al moverse.
static func _balanceo(time: float, moving: bool) -> float:
	var speed := 18.0 if moving else 3.0
	var amount := 2.0 if moving else 0.6
	return sin(time * speed) * amount


## Solo las filas de la parte baja del cuerpo se mueven al caminar.
static func _balanceo_pierna(time: float, moving: bool, row_y: int, col_x: int) -> float:
	if not moving or row_y <= 21:
		return 0.0
	var phase := 0.0 if col_x < 12 else PI
	return sin(time * 18.0 + phase) * 3.0
