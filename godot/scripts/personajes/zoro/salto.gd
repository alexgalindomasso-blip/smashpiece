extends Node2D
## Efecto de salto con estela de corte. Editable en personajes/zoro/salto.tscn.

@onready var arco_a: Line2D = $ArcoA
@onready var arco_b: Line2D = $ArcoB
@onready var racha: Line2D = $Racha


func actualizar(time: float) -> void:
	var sweep := fmod(time * 14.0, TAU)
	var center := Vector2(0, -8)
	var points_a := PackedVector2Array()
	var points_b := PackedVector2Array()
	var steps := 12
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var angle: float = sweep + lerp(-2.2, -0.4, t)
		var radius: float = lerp(28.0, 14.0, t)
		points_a.append(center + Vector2(cos(angle), sin(angle)) * radius)
		points_b.append(center + Vector2(cos(angle + 0.35), sin(angle + 0.35)) * (radius - 6.0))
	arco_a.points = points_a
	arco_b.points = points_b
	var drop := 10.0 + sin(time * 20.0) * 3.0
	racha.points = PackedVector2Array([
		Vector2(-14, drop), Vector2(-4, drop + 8),
		Vector2(4, drop + 8), Vector2(14, drop),
	])
