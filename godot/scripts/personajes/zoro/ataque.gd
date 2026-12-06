extends Node2D
## Efecto de arco de espada. Editable en personajes/zoro/ataque.tscn.

@export var normal_reach := 50.0
@export var special_reach := 85.0

@onready var arco_ext: Line2D = $ArcoExt
@onready var arco_int: Line2D = $ArcoInt


func configurar(normal: float, special: float) -> void:
	normal_reach = normal
	special_reach = special


func actualizar(special: bool) -> void:
	var reach := special_reach if special else normal_reach
	var center := Vector2(12, -31)
	var points_ext := PackedVector2Array()
	var points_int := PackedVector2Array()
	var steps := 16
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var angle: float = lerp(-1.4, 1.4, t)
		points_ext.append(center + Vector2(cos(angle), sin(angle)) * reach)
		points_int.append(center + Vector2(cos(angle), sin(angle)) * (reach - 8.0))
	arco_ext.points = points_ext
	arco_int.points = points_int
