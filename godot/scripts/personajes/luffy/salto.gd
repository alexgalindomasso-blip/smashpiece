extends Node2D
## Efecto de salto elástico. Editable en personajes/luffy/salto.tscn.

@onready var muelle: Line2D = $Muelle
@onready var estela: Line2D = $Estela
@onready var sombra: Polygon2D = $Sombra


func actualizar(time: float) -> void:
	var pulse := 1.0 + sin(time * 22.0) * 0.12
	var stretch := 18.0 * pulse
	muelle.points = PackedVector2Array([
		Vector2(-6, -4), Vector2(0, -4 - stretch * 0.35),
		Vector2(6, -4 - stretch * 0.7), Vector2(0, -4 - stretch),
		Vector2(-4, -4 - stretch * 1.25), Vector2(0, -4 - stretch * 1.5),
	])
	estela.points = PackedVector2Array([
		Vector2(-10, 2), Vector2(-4, 10 + stretch * 0.2),
		Vector2(4, 10 + stretch * 0.2), Vector2(10, 2),
	])
	var s := 8.0 + sin(time * 18.0) * 2.0
	sombra.polygon = PackedVector2Array([
		Vector2(-s, 6), Vector2(s, 6), Vector2(s * 0.6, 12), Vector2(-s * 0.6, 12),
	])
