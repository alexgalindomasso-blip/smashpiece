extends Node2D
## Efecto de puño elástico. Editable en personajes/luffy/ataque.tscn.

@export var normal_reach := 60.0
@export var special_reach := 110.0

@onready var contorno: Line2D = $Contorno
@onready var piel: Line2D = $Piel
@onready var puno: Polygon2D = $Puno


func configurar(normal: float, special: float) -> void:
	normal_reach = normal
	special_reach = special


func actualizar(special: bool) -> void:
	var reach := special_reach if special else normal_reach
	contorno.points = PackedVector2Array([Vector2(4, -29), Vector2(reach, -29)])
	piel.points = PackedVector2Array([Vector2(4, -33), Vector2(reach, -33)])
	puno.polygon = PackedVector2Array([
		Vector2(reach - 7, -40), Vector2(reach + 7, -40),
		Vector2(reach + 7, -26), Vector2(reach - 7, -26),
	])
