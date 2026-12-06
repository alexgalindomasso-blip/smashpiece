extends RefCounted
## Pantalla 1 — título y elección de modo.
## Dibujado a mano sobre el fondo de mar; los clics se resuelven con clic_en().

const UI = preload("res://scripts/pantallas/ui.gd")
const Mar = preload("res://scripts/pantallas/mar.gd")

const BTN_COMBATE := Rect2(300, 268, 360, 56)
const BTN_UNIRSE := Rect2(300, 342, 360, 56)


## Dibuja marca, eslogan y los dos botones centrales.
static func pintar(game: Node2D) -> void:
	Mar.pintar(game, game.elapsed)
	var font: Font = game.font

	UI.huesos_cruzados(game, Vector2(248, 148), 1.15)
	UI.huesos_cruzados(game, Vector2(712, 148), 1.15)
	UI.titulo_pirata(game, font, "SMASH PIECE", 168, 58, Color("#f3e2b0"))
	UI.centrado(game, font, "·  LA PRÓXIMA LEYENDA ERES TÚ  ·", 208, 15, Color("#c4a56a"))
	UI.cordaje(game, Vector2(480, 224), 118.0)

	var mouse: Vector2 = game.get_local_mouse_position()
	UI.pintar_boton(game, font, BTN_COMBATE, "ENTRAR EN COMBATE", UI.contiene(BTN_COMBATE, mouse), true)
	UI.pintar_boton(game, font, BTN_UNIRSE, "UNIRSE A PARTIDA", UI.contiene(BTN_UNIRSE, mouse), false)


## Devuelve "combat", "join" o "" según el punto pulsado.
static func clic_en(point: Vector2) -> String:
	if UI.contiene(BTN_COMBATE, point):
		return "combat"
	if UI.contiene(BTN_UNIRSE, point):
		return "join"
	return ""
