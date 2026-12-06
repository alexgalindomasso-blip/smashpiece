@tool
extends Node2D
## Cielo a bandas. Edita top_color / bottom_color en el inspector.

@export var top_color := Color("#183749"):
	set(value):
		top_color = value
		queue_redraw()

@export var bottom_color := Color("#6a8e89"):
	set(value):
		bottom_color = value
		queue_redraw()

@export var bands: int = 54:
	set(value):
		bands = maxi(1, value)
		queue_redraw()

@export var size := Vector2(960, 540):
	set(value):
		size = value
		queue_redraw()


func _draw() -> void:
	var band_h: float = size.y / float(bands)
	for i in range(bands):
		var blend: float = float(i) / float(bands)
		draw_rect(Rect2(0, i * band_h, size.x, band_h + 1.0), top_color.lerp(bottom_color, blend))
