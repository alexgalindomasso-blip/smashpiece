@tool
extends Node2D
## Rectángulo de color editable en el inspector (posición, tamaño, color).

@export var size := Vector2(32, 32):
	set(value):
		size = value
		queue_redraw()

@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color)
