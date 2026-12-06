extends RefCounted
## Fondo de mar del East Blue para las pantallas de menú.
## Cielo, islas lejanas, oleaje y viñeta suave para legibilidad del título.

const H = preload("res://scripts/escenarios/helpers.gd")


static func pintar(canvas: Node2D, time: float) -> void:
	H.degradado_cielo(canvas, Color("#122836"), Color("#4a7a86"))
	# Sol lejano con halo.
	canvas.draw_circle(Vector2(720, 130), 70, Color("#c6bd8b88"))
	canvas.draw_circle(Vector2(720, 130), 46, Color("#d4c89a55"))
	H.nubes_derivando(canvas, time, "#5a8088", 6, 1.2)
	# Islas al horizonte.
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(0, 300), Vector2(0, 250), Vector2(70, 235), Vector2(140, 270),
		Vector2(220, 255), Vector2(300, 300),
	]), Color("#2a4e58"))
	canvas.draw_colored_polygon(PackedVector2Array([
		Vector2(700, 300), Vector2(760, 255), Vector2(840, 240), Vector2(920, 265),
		Vector2(960, 290), Vector2(960, 300),
	]), Color("#294c56"))
	# Mar abierto y líneas de oleaje.
	H.rectangulo(canvas, 0, 300, 960, 240, "#1f4d5a")
	H.rectangulo(canvas, 0, 302, 960, 2, "#6a9292")
	for i in range(55):
		var y: float = 310 + (i * 17) % 210
		var x: float = fmod(i * 71 + time * (2.5 + i % 4), 1040) - 40
		H.rectangulo(canvas, x, y, 10 + (i % 5) * 8, 2, "#2f6270" if i % 2 == 0 else "#3a7380")
	# Barcos-escenario a distintas alturas (parallax).
	H.barcos_escenario(canvas, time)
	# Viñeta para que el título se lea mejor.
	canvas.draw_rect(Rect2(0, 0, 960, 540), Color(0.05, 0.1, 0.14, 0.28))
	# Espuma en primer plano.
	for i in range(12):
		var sx: float = fmod(i * 83 + time * 10, 1000)
		var sy: float = 500 + (i * 11) % 30
		H.rectangulo(canvas, sx, sy, 20, 2, "#4a7a82")
