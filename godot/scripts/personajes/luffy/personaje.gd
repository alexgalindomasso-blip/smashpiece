extends Node2D
## Luffy editable: abre escena.tscn en el editor 2D para mover sprite / ataque / salto.

@export var normal_reach := 60.0
@export var special_reach := 110.0

@onready var cuerpo: Sprite2D = $Cuerpo
@onready var ataque: Node2D = $Ataque
@onready var salto: Node2D = $Salto

var _cuerpo_base_y: float = 0.0


func _ready() -> void:
	_cuerpo_base_y = cuerpo.position.y
	if ataque.has_method("configurar"):
		ataque.configurar(normal_reach, special_reach)


## facing: 1 derecha, -1 izquierda. Origen del nodo = pies.
func actualizar(
	facing: int,
	time: float,
	moving: bool,
	attacking: bool,
	special: bool,
	jumping: bool = false,
	alpha: float = 1.0
) -> void:
	scale.x = float(facing)
	scale.y = 1.0
	modulate.a = alpha
	if jumping:
		cuerpo.position.y = _cuerpo_base_y - 4.0 + sin(time * 20.0) * 1.2
	else:
		var bob_speed := 18.0 if moving else 3.0
		var bob_amt := 2.0 if moving else 0.6
		cuerpo.position.y = _cuerpo_base_y + sin(time * bob_speed) * bob_amt
	ataque.visible = attacking
	if attacking and ataque.has_method("actualizar"):
		ataque.actualizar(special)
	salto.visible = jumping
	if jumping and salto.has_method("actualizar"):
		salto.actualizar(time)
