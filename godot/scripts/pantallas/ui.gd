extends RefCounted
## Utilidades de UI compartidas: texto, botones, tarjetas y prueba de clic.
## Resolución de referencia del juego: 960×540.
## Estética pirata: madera, latón, cordaje y tipografía condensada.

const VIEW := Vector2(960, 540)


static func texto(canvas: CanvasItem, font: Font, value: String, at: Vector2, size: int, color: Color) -> void:
	canvas.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func centrado(canvas: CanvasItem, font: Font, value: String, y: float, size: int, color: Color) -> void:
	var width: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	texto(canvas, font, value, Vector2((VIEW.x - width) * 0.5, y), size, color)


## Título con sombra y contorno oscuro (cartel de búsqueda).
static func titulo_pirata(canvas: CanvasItem, font: Font, value: String, y: float, size: int, fill: Color = Color("#f3e2b0")) -> void:
	var width: float = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := Vector2((VIEW.x - width) * 0.5, y)
	var sombra := Color("#0c1a20")
	for d in [Vector2(3, 3), Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(-1, -1), Vector2(1, 1)]:
		texto(canvas, font, value, at + d, size, sombra)
	texto(canvas, font, value, at, size, fill)


## Motivo de cordaje / nudos bajo el eslogan.
static func cordaje(canvas: CanvasItem, center: Vector2, half_w: float = 110.0) -> void:
	var oro := Color("#c39150")
	var oscuro := Color("#6a4a28")
	canvas.draw_line(center + Vector2(-half_w, 0), center + Vector2(half_w, 0), oscuro, 4.0)
	canvas.draw_line(center + Vector2(-half_w, 0), center + Vector2(half_w, 0), oro, 2.0)
	for sx in [-1.0, 1.0]:
		var knot := center + Vector2(sx * half_w, 0)
		canvas.draw_circle(knot, 6, oscuro)
		canvas.draw_circle(knot, 4, oro)
		canvas.draw_circle(knot, 1.5, Color("#f3e2b0"))
	# Nudo central.
	canvas.draw_circle(center, 5, oscuro)
	canvas.draw_circle(center, 3, oro)


## Huesos cruzados minimalistas a los lados del título.
static func huesos_cruzados(canvas: CanvasItem, at: Vector2, scale_by: float = 1.0) -> void:
	var col := Color("#d4c6a0")
	var a := at + Vector2(-14, -8) * scale_by
	var b := at + Vector2(14, 8) * scale_by
	var c := at + Vector2(-14, 8) * scale_by
	var d := at + Vector2(14, -8) * scale_by
	canvas.draw_line(a, b, col, 3.0 * scale_by)
	canvas.draw_line(c, d, col, 3.0 * scale_by)
	canvas.draw_circle(a, 3.5 * scale_by, col)
	canvas.draw_circle(b, 3.5 * scale_by, col)
	canvas.draw_circle(c, 3.5 * scale_by, col)
	canvas.draw_circle(d, 3.5 * scale_by, col)


## Rectángulo de botón centrado horizontalmente a la altura dada.
static func rect_boton(center_y: float, width: float = 320.0, height: float = 52.0) -> Rect2:
	return Rect2((VIEW.x - width) * 0.5, center_y - height * 0.5, width, height)


## Botón de tablón de madera con herrajes de latón.
static func pintar_boton(
	canvas: CanvasItem,
	font: Font,
	rect: Rect2,
	label: String,
	hovered: bool,
	primary: bool = true
) -> void:
	var wood_dark := Color("#5a221c") if primary else Color("#1c3038")
	var wood := Color("#8a3a2e") if primary else Color("#2a4550")
	var wood_light := Color("#a84a3a") if primary else Color("#3a5a64")
	var brass := Color("#e8c48a") if hovered else Color("#c39150")
	var brass_dark := Color("#8a6230")
	if hovered:
		wood = wood.lightened(0.1)
		wood_light = wood_light.lightened(0.08)

	# Sombra del tablón.
	canvas.draw_rect(Rect2(rect.position + Vector2(4, 5), rect.size), Color(0, 0, 0, 0.35))
	# Cuerpo.
	canvas.draw_rect(rect, wood_dark)
	canvas.draw_rect(Rect2(rect.position + Vector2(3, 3), rect.size - Vector2(6, 6)), wood)
	# Vetas de madera.
	for i in range(4):
		var y: float = rect.position.y + 10 + i * ((rect.size.y - 16) / 3.5)
		canvas.draw_line(
			Vector2(rect.position.x + 10, y),
			Vector2(rect.end.x - 10, y + (1 if i % 2 == 0 else -1)),
			wood_light if i % 2 == 0 else wood_dark,
			1.0
		)
	# Marco de latón.
	canvas.draw_rect(rect, brass, false, 3.0)
	canvas.draw_rect(Rect2(rect.position + Vector2(2, 2), rect.size - Vector2(4, 4)), brass_dark, false, 1.0)
	# Clavos / remaches en esquinas.
	for corner in [
		rect.position + Vector2(8, 8),
		Vector2(rect.end.x - 8, rect.position.y + 8),
		Vector2(rect.position.x + 8, rect.end.y - 8),
		rect.end - Vector2(8, 8),
	]:
		canvas.draw_circle(corner, 3.5, brass_dark)
		canvas.draw_circle(corner, 2.0, brass)

	var size := 20
	var text_w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var text_pos := Vector2(rect.position.x + (rect.size.x - text_w) * 0.5, rect.position.y + 35)
	var ink := Color("#f3e2b0") if primary else Color("#d5d7bf")
	texto(canvas, font, label, text_pos + Vector2(1, 1), size, Color("#1a1008aa"))
	texto(canvas, font, label, text_pos, size, ink)


## Tarjeta seleccionable (personaje o escenario).
static func pintar_tarjeta(
	canvas: CanvasItem,
	font: Font,
	rect: Rect2,
	title: String,
	subtitle: String,
	selected: bool,
	hovered: bool
) -> void:
	var fill := Color("#17313bcc") if not selected else Color("#2a4a52ee")
	var border := Color("#e8c48a") if selected else (Color("#6a8e89") if hovered else Color("#3a5560"))
	canvas.draw_rect(Rect2(rect.position + Vector2(3, 4), rect.size), Color(0, 0, 0, 0.25))
	canvas.draw_rect(rect, fill)
	canvas.draw_rect(rect, border, false, 2.0 if selected or hovered else 1.0)
	for corner in [
		rect.position + Vector2(6, 6),
		Vector2(rect.end.x - 6, rect.position.y + 6),
		Vector2(rect.position.x + 6, rect.end.y - 6),
		rect.end - Vector2(6, 6),
	]:
		canvas.draw_circle(corner, 2.0, border)
	texto(canvas, font, title, rect.position + Vector2(14, 28), 15, Color("#f5edd8") if selected else Color("#d5d7bf"))
	texto(canvas, font, subtitle, rect.position + Vector2(14, 48), 12, Color("#a8bab5"))


static func contiene(rect: Rect2, point: Vector2) -> bool:
	return rect.has_point(point)
