@tool
extends Node2D
## Círculo de color editable en el inspector.

@export var radius := 20.0:
	set(value):
		radius = value
		queue_redraw()

@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
