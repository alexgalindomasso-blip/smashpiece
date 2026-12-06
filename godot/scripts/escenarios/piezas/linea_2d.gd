@tool
extends Node2D
## Línea editable (p. ej. jarcias del mástil).

@export var to := Vector2(100, 0):
	set(value):
		to = value
		queue_redraw()

@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()

@export var width := 2.0:
	set(value):
		width = value
		queue_redraw()


func _draw() -> void:
	draw_line(Vector2.ZERO, to, color, width)
