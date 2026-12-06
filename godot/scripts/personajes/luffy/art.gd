extends RefCounted
## Monkey D. Luffy — sprite pixel original (sin assets comerciales).

const SpritePainter = preload("res://scripts/personajes/sprite_painter.gd")

const NORMAL_REACH := 60.0
const SPECIAL_REACH := 110.0

## Cada cadena es una fila del sprite. Las claves van a Palette.COLORS (`.` = vacío).
const SPRITE := [
	"..........hhhh..........",
	".......hhhhhhhhh........",
	"......hyyyyyyyyyh.......",
	"....hhyyyyyyyyyyyhh.....",
	"...hyyyyrrrrryyyyyyh....",
	"..hhhhhhhhhhhhhhhhhhh...",
	"......kksssssskk........",
	"......kssksksssk........",
	".......ssssssss.........",
	"........ssssss..........",
	"......rrssssrrrr........",
	".....rrrrssrrrrrr.......",
	"....ssrrrssrrrrss.......",
	"...sssrrrssrrrrsss......",
	"...sssrrrssrrrrsss......",
	"...ss.rrrrrrrrr.ss......",
	"...ss.rrrrrrrrr.ss......",
	"...ss.rrrrrrrrr.ss......",
	"......yyyyyyyyy.........",
	"......bbbbbbbbb.........",
	"......bbbbbbbbb.........",
	"......bbb...bbb.........",
	"......bbb...bbb.........",
	"......www...www.........",
	"......sss...sss.........",
	"......sss...sss.........",
	"......sss...sss.........",
	".....kkkk...kkkk........",
	".....yyyy...yyyy........",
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
		_dibujar_golpe_gomu(canvas, at, facing, special)
	SpritePainter.pintar(canvas, SPRITE, at, facing, time, moving, alpha)


## Brazo elástico: contorno oscuro, piel y puño.
static func _dibujar_golpe_gomu(canvas: Node2D, at: Vector2, facing: int, special: bool) -> void:
	var reach := SPECIAL_REACH if special else NORMAL_REACH
	var start := at + Vector2(4 * facing, -33)
	canvas.draw_line(start + Vector2(0, 4), start + Vector2(reach * facing, 4), Color("#8e5d46"), 11)
	canvas.draw_line(start, start + Vector2(reach * facing, 0), Color("#efb786"), 9)
	canvas.draw_rect(Rect2(start + Vector2(reach * facing - 7, -7), Vector2(14, 14)), Color("#f2c496"))
