extends RefCounted
## Roronoa Zoro — sprite pixel original (sin assets comerciales).

const SpritePainter = preload("res://scripts/personajes/sprite_painter.gd")

const NORMAL_REACH := 50.0
const SPECIAL_REACH := 85.0

## Cada cadena es una fila del sprite. Las claves van a Palette.COLORS (`.` = vacío).
const SPRITE := [
	".........ggg............",
	".......gggggggg.........",
	"......ggGggGgggg........",
	"......gggggggggg........",
	"......ssssssssss........",
	"......ssksksssss........",
	"......ssssssspss........",
	".......ssssssss.........",
	"........ssssss..........",
	"......GGssssGGG.........",
	".....GGGssssGGGG........",
	"....ssGGssssGGGss.......",
	"...sssGGssssGGGsss......",
	"...sssGGssssGGGsss......",
	"...ss.GGssssGGG.ss......",
	"...ss.GGGssGGGG.ss......",
	"...ss.GGGGGGGGG.ss......",
	"......rrrrrrrrr..t......",
	".....ttttttttttttt......",
	"......GGGGGGGGG..t......",
	"......GGGGGGGGG.........",
	"......GGG...GGG.........",
	"......GGG...GGG.........",
	"......GGG...GGG.........",
	"......GGG...GGG.........",
	"......kkk...kkk.........",
	"......kkk...kkk.........",
	".....kkkk...kkkk........",
	".....kkkk...kkkk........",
]


static func pintar(
	canvas: Node2D,
	at: Vector2,
	facing: int,
	time: float,
	moving: bool,
	attacking: bool,
	special: bool,
	alpha: float = 1.0
) -> void:
	if attacking:
		_dibujar_arco_espada(canvas, at, facing, special)
	SpritePainter.pintar(canvas, SPRITE, at, facing, time, moving, alpha)


## Arco de corte de espada (alcance mayor en el especial).
static func _dibujar_arco_espada(canvas: Node2D, at: Vector2, facing: int, special: bool) -> void:
	var reach := SPECIAL_REACH if special else NORMAL_REACH
	var center := at + Vector2(12 * facing, -31)
	var outer_from: float
	var outer_to: float
	var inner_from: float
	var inner_to: float
	if facing == 1:
		outer_from = -1.4
		outer_to = 1.4
		inner_from = -1.2
		inner_to = 1.2
	else:
		outer_from = 1.8
		outer_to = 4.5
		inner_from = 2.0
		inner_to = 4.3
	canvas.draw_arc(center, reach, outer_from, outer_to, 16, Color("#b4eed5"), 7)
	canvas.draw_arc(center, reach - 8, inner_from, inner_to, 16, Color("#efffe0"), 3)
