extends RefCounted
## Pantalla 2 — elección de personaje, escenario y (si aplica) código de sala.

const UI = preload("res://scripts/pantallas/ui.gd")
const Mar = preload("res://scripts/pantallas/mar.gd")
const FighterArt = preload("res://scripts/personajes/fighter_art.gd")

const CHARACTERS := [
	{"id": "luffy", "name": "MONKEY D. LUFFY", "role": "Capitán · cuerpo a cuerpo"},
	{"id": "zoro", "name": "RORONOA ZORO", "role": "Espadachín · tres espadas"},
]

const SCENARIOS := [
	{"id": "thousand_sunny", "name": "THOUSAND SUNNY", "region": "East Blue"},
	{"id": "alabasta", "name": "ALABASTA", "region": "Grand Line"},
	{"id": "skypiea", "name": "UPPER YARD", "region": "Skypiea"},
]

const BTN_ATRAS := Rect2(40, 480, 140, 40)
const BTN_LUCHAR := Rect2(720, 480, 200, 40)
const CODE_BOX := Rect2(330, 412, 300, 40)


static func rect_personaje(index: int) -> Rect2:
	return Rect2(80 + index * 260, 110, 240, 130)


static func rect_escenario(index: int) -> Rect2:
	return Rect2(80 + index * 280, 300, 260, 80)


## Dibuja tarjetas de personaje/escenario y el campo de código si intent == join.
static func pintar(game: Node2D) -> void:
	Mar.pintar(game, game.elapsed)
	game.draw_rect(Rect2(0, 0, 960, 540), Color(0.04, 0.08, 0.1, 0.45))
	var font: Font = game.font
	var mouse: Vector2 = game.get_local_mouse_position()
	var joining: bool = game.intent == "join"

	UI.centrado(game, font, "PREPARA EL COMBATE", 48, 28, Color("#f5edd8"))
	var subtitle := "Elige luchador y escenario" if not joining else "Elige luchador, escenario y código de sala"
	UI.centrado(game, font, subtitle, 78, 14, Color("#a8bab5"))

	UI.texto(game, font, "01  PERSONAJE", Vector2(80, 100), 12, Color("#c65342"))
	for i in range(CHARACTERS.size()):
		var ch: Dictionary = CHARACTERS[i]
		var rect := rect_personaje(i)
		var selected: bool = game.character == ch["id"]
		UI.pintar_tarjeta(game, font, rect, str(ch["name"]), str(ch["role"]), selected, UI.contiene(rect, mouse))
		# Miniatura del sprite dentro de la tarjeta.
		FighterArt.pintar(
			game, str(ch["id"]),
			rect.position + Vector2(180, 100),
			-1 if i == 0 else 1,
			game.elapsed, false, false, false,
			1.0 if selected else 0.7
		)

	UI.texto(game, font, "02  ESCENARIO", Vector2(80, 285), 12, Color("#c65342"))
	for i in range(SCENARIOS.size()):
		var sc: Dictionary = SCENARIOS[i]
		var rect := rect_escenario(i)
		var selected: bool = game.escenario == sc["id"]
		UI.pintar_tarjeta(game, font, rect, str(sc["name"]), str(sc["region"]), selected, UI.contiene(rect, mouse))

	if joining:
		UI.texto(game, font, "03  CÓDIGO DE SALA", Vector2(80, 400), 12, Color("#c65342"))
		var code_hover := UI.contiene(CODE_BOX, mouse)
		game.draw_rect(CODE_BOX, Color("#17313bee"))
		game.draw_rect(CODE_BOX, Color("#e8c48a") if code_hover or game.code_focus else Color("#3a5560"), false, 2.0)
		var code_text: String = game.room_code if game.room_code != "" else "ABCDE"
		var code_color := Color("#f5edd8") if game.room_code != "" else Color("#6a8e89")
		var blink: bool = int(game.elapsed * 2) % 2 == 0 and game.code_focus
		UI.texto(game, font, code_text + ("|" if blink else ""), CODE_BOX.position + Vector2(18, 27), 20, code_color)

	UI.pintar_boton(game, font, BTN_ATRAS, "← ATRÁS", UI.contiene(BTN_ATRAS, mouse), false)
	var can_start := _puede_empezar(game)
	var fight_label := "UNIRSE" if joining else "¡A LUCHAR!"
	UI.pintar_boton(game, font, BTN_LUCHAR, fight_label, can_start and UI.contiene(BTN_LUCHAR, mouse), can_start)
	if not can_start and joining:
		UI.centrado(game, font, "Introduce un código de 5 caracteres", 470, 12, Color("#efb99b"))


## Acciones: "character:id", "escenario:id", "code_focus", "back", "start" o "".
static func clic_en(point: Vector2, game: Node2D) -> String:
	for i in range(CHARACTERS.size()):
		if UI.contiene(rect_personaje(i), point):
			return "character:" + str(CHARACTERS[i]["id"])
	for i in range(SCENARIOS.size()):
		if UI.contiene(rect_escenario(i), point):
			return "escenario:" + str(SCENARIOS[i]["id"])
	if game.intent == "join" and UI.contiene(CODE_BOX, point):
		return "code_focus"
	if UI.contiene(BTN_ATRAS, point):
		return "back"
	if UI.contiene(BTN_LUCHAR, point) and _puede_empezar(game):
		return "start"
	return ""


## Edita el código de sala (A–Z / 2–9, máx. 5) cuando el campo tiene foco.
static func manejar_tecla(game: Node2D, event: InputEventKey) -> void:
	if game.intent != "join" or not game.code_focus:
		return
	if event.keycode == KEY_BACKSPACE:
		if game.room_code.length() > 0:
			game.room_code = game.room_code.substr(0, game.room_code.length() - 1)
		return
	if event.keycode == KEY_ESCAPE:
		return
	var ch := char(event.unicode).to_upper()
	if ch.length() == 1 and ch in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" and game.room_code.length() < 5:
		game.room_code += ch


static func _puede_empezar(game: Node2D) -> bool:
	if game.intent == "join":
		return game.room_code.length() == 5
	return true
