extends RefCounted
## Pantalla 3 — combate. Escenario y luchadores son escenas 2D; aquí va el HUD.

const UI = preload("res://scripts/pantallas/ui.gd")
const EscenarioArt = preload("res://scripts/escenarios/escenario_art.gd")
const FighterArt = preload("res://scripts/personajes/fighter_art.gd")


## Sincroniza nodos de lucha y dibuja etiquetas / overlays / partículas.
static func pintar(game: Node2D) -> void:
	var offset := Vector2(randf_range(-game.shake, game.shake), randf_range(-game.shake, game.shake))
	EscenarioArt.aplicar_shake(offset)
	FighterArt.sincronizar(game, game.players, game.positions, game.elapsed, offset)

	game.draw_set_transform(offset)
	for i in range(game.players.size()):
		var p: Dictionary = game.players[i]
		if int(p.get("stocks", 3)) <= 0:
			continue
		var point: Vector2 = game.positions[i]
		_sombra(game, point)
		var color := Color("#f5c875") if i == 0 else Color("#83d3b5")
		var tag := "P%d" % (i + 1)
		if game.mode != "preview" and game.slot == i:
			tag += " · TÚ"
		elif game.mode == "practice" and i == 1:
			tag += " · CPU"
		var tag_width: float = game.font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		game.draw_rect(Rect2(point.x - tag_width / 2 - 8, point.y - 88, tag_width + 16, 21), Color("#17313be0"))
		UI.texto(game, game.font, tag, Vector2(point.x - tag_width / 2, point.y - 73), 12, color)
		game.draw_colored_polygon(PackedVector2Array([
			Vector2(point.x - 4, point.y - 62),
			Vector2(point.x + 4, point.y - 62),
			Vector2(point.x, point.y - 57),
		]), color)
		if int(p.get("attack", 0)) > 0 and p.get("kind", "") == "special":
			var shout := "GOMU GOMU!" if p["character"] == "luffy" else "ONIGIRI!"
			UI.texto(game, game.font, shout, point + Vector2(-35, -100), 13, color)

	for particle in game.particles:
		var size: float = maxf(2, float(particle["life"]) * 16)
		game.draw_rect(Rect2(particle["p"], Vector2(size, size)), Color("#ffe7a4"))

	game.draw_set_transform(Vector2.ZERO)
	_etiquetas_esquina(game)
	_superposiciones_estado(game)
	game.draw_rect(Rect2(0, 537, 960, 3), Color("#102c37"))


static func _sombra(game: Node2D, point: Vector2) -> void:
	game.draw_set_transform(point + Vector2(0, 2), 0, Vector2(1, 0.23))
	game.draw_circle(Vector2.ZERO, 24, Color("#14282b80"))
	game.draw_set_transform(Vector2.ZERO)


static func _etiquetas_esquina(game: Node2D) -> void:
	var stage_labels: Dictionary = EscenarioArt.etiquetas(game.escenario)
	var region: String = str(stage_labels["region"])
	var stage_name: String = str(stage_labels["stage"])
	var region_w: float = game.font.get_string_size(region, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var stage_w: float = game.font.get_string_size(stage_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	game.draw_rect(Rect2(20, 18, region_w + 22, 27), Color("#112730c0"))
	UI.texto(game, game.font, region, Vector2(31, 36), 12, Color("#d5d7bf"))
	game.draw_rect(Rect2(940 - stage_w - 30, 18, stage_w + 22, 27), Color("#112730c0"))
	UI.texto(game, game.font, stage_name, Vector2(940 - stage_w - 20, 36), 12, Color("#d5d7bf"))


static func _superposiciones_estado(game: Node2D) -> void:
	match game.state:
		"countdown":
			UI.centrado(game, game.font, str(game.countdown) if game.countdown > 0 else "¡LUCHA!", 176, 65, Color("#f7d48c"))
		"waiting":
			game.draw_rect(Rect2(265, 115, 430, 73), Color("#102730ec"))
			UI.centrado(game, game.font, "ESPERANDO A TU RIVAL", 145, 20, Color("#efd598"))
			UI.centrado(game, game.font, "Comparte el código " + game.room_code, 171, 16, Color("#a8bab5"))
		"finished":
			game.draw_rect(Rect2(240, 115, 480, 100), Color("#102730ee"))
			var title: String = "EMPATE" if game.winner == -1 else ("¡VICTORIA!" if game.winner == game.slot else "FIN DEL COMBATE")
			UI.centrado(game, game.font, title, 157, 34, Color("#f5cc7e"))
			UI.centrado(game, game.font, "Pide la revancha o vuelve al menú", 189, 16, Color("#a6bab6"))
		"connecting":
			UI.centrado(game, game.font, "CONECTANDO CON EL SERVIDOR…", 145, 20, Color("#f7d48c"))
		"error", "disconnected":
			game.draw_rect(Rect2(100, 120, 760, 80), Color("#102730ee"))
			UI.centrado(game, game.font, "CONEXIÓN INTERRUMPIDA", 151, 22, Color("#efb99b"))
			UI.centrado(game, game.font, game.status_message, 180, 15, Color("#d1d5c7"))
