extends Node2D
## Smash Piece — orquestador del cliente.
## Gestiona el flujo de pantallas (inicio → selección → lucha)
## y la partida en red contra el servidor PHP autoritativo.

const EscenarioArt = preload("res://scripts/escenarios/escenario_art.gd")
const FighterArt = preload("res://scripts/personajes/fighter_art.gd")
const PantallaInicio = preload("res://scripts/pantallas/inicio.gd")
const PantallaSeleccion = preload("res://scripts/pantallas/seleccion.gd")
const PantallaLucha = preload("res://scripts/pantallas/lucha.gd")

## Pantalla activa: "inicio" | "seleccion" | "lucha"
var screen: String = "inicio"
## Intención elegida en el título: "practice" (vs CPU) o "join" (código de sala).
var intent: String = "practice"

var socket := WebSocketPeer.new()
var http := HTTPRequest.new()
## Modo de partida enviado al servidor: preview, practice, join, create, quick.
var mode: String = "preview"
var character: String = "luffy"
var escenario: String = "thousand_sunny"
var room_code: String = ""
## Si el campo de código de sala tiene el foco de teclado.
var code_focus: bool = false
## API Slim HTTP (config / salud). El combate sigue por WebSocket.
var api_url: String = "http://127.0.0.1:8080"
var server_url: String = "ws://127.0.0.1:8080/ws"
var tick_hz: int = 30
var _boot_mode: String = "preview"
var _config_lista: bool = false
## Estado de la sala según el servidor (waiting, countdown, playing…).
var state: String = "preview"
var slot: int = 0
var players: Array = []
## Posiciones interpoladas en cliente (suavizado visual).
var positions: Array[Vector2] = [Vector2(330, 390), Vector2(630, 390)]
var elapsed: float = 0
var send_timer: float = 0
var bridge_timer: float = 0
var ping_timer: float = 0
var latency: int = 0
var match_time: int = 180
var countdown: int = 3
var winner: int = -1
var joined: bool = false
var connecting: bool = false
var event_id: int = 0
var particles: Array = []
var shake: float = 0
var sound_enabled: bool = true
var sound_player := AudioStreamPlayer.new()
var js_callback: JavaScriptObject
var font: Font = ThemeDB.fallback_font
var status_message: String = ""
var last_snapshot_ms: int = 0
var touch_buttons: Dictionary = {}
var focus_active: bool = true


func _ready() -> void:
	var cartel: FontFile = load("res://fonts/BarlowCondensed-Bold.ttf") as FontFile
	if cartel:
		font = cartel
	add_child(sound_player)
	add_child(http)
	http.request_completed.connect(_on_config_http)
	players = [jugador_vista_previa("luffy", 330, 1), jugador_vista_previa("zoro", 630, -1)]
	_boot_mode = "preview"
	if OS.has_feature("web"):
		# Parámetros de la URL del iframe (mode, character, escenario, room).
		var texto: String = str(JavaScriptBridge.eval("JSON.stringify(Object.fromEntries(new URLSearchParams(location.search)))"))
		var options = JSON.parse_string(texto)
		if options is Dictionary:
			_boot_mode = str(options.get("mode", "preview"))
			character = str(options.get("character", "luffy"))
			escenario = str(options.get("escenario", options.get("arena", "thousand_sunny")))
			room_code = str(options.get("room", ""))
		api_url = str(JavaScriptBridge.eval("location.protocol+'//'+location.host"))
		server_url = str(JavaScriptBridge.eval("(location.protocol==='https:'?'wss://':'ws://')+location.host+'/ws'"))
		js_callback = JavaScriptBridge.create_callback(_on_js_command)
		var window := JavaScriptBridge.get_interface("window")
		window.grandLineCallback = js_callback
		JavaScriptBridge.eval("window.addEventListener('message',e=>{if(e.origin===location.origin&&e.data?.target==='grandline')window.grandLineCallback(JSON.stringify(e.data))});")
	else:
		# Argumentos: --api=http://… --server=ws://…/ws --mode= --room= --character= --escenario=
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--api="):
				api_url = arg.trim_prefix("--api=").rstrip("/")
			elif arg.begins_with("--server="):
				server_url = arg.trim_prefix("--server=")
			elif arg.begins_with("--mode="):
				_boot_mode = arg.trim_prefix("--mode=")
			elif arg.begins_with("--room="):
				room_code = arg.trim_prefix("--room=")
			elif arg.begins_with("--character="):
				character = arg.trim_prefix("--character=")
			elif arg.begins_with("--escenario=") or arg.begins_with("--arena="):
				escenario = arg.get_slice("=", 1)
	escenario = _normalizar_escenario(escenario)
	_sincronizar_plantilla_previa()
	_pedir_config_slim()


## GET /smashpiece/config (API Slim). Si falla, sigue con ws por defecto.
func _pedir_config_slim() -> void:
	var err := http.request(api_url + "/smashpiece/config")
	if err != OK:
		_continuar_arranque()


func _on_config_http(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if code == 200:
		var parsed = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary and bool(parsed.get("ok", false)):
			_aplicar_config_slim(parsed)
	_continuar_arranque()


func _aplicar_config_slim(cfg: Dictionary) -> void:
	_config_lista = true
	if str(cfg.get("ws", "")) != "":
		server_url = str(cfg["ws"])
	tick_hz = int(cfg.get("hz", tick_hz))
	match_time = int(cfg.get("duracion_segundos", match_time))


func _continuar_arranque() -> void:
	var match_modes := ["practice", "join", "create", "quick"]
	if _boot_mode in match_modes:
		mode = _boot_mode
		intent = "join" if _boot_mode == "join" else "practice"
		screen = "lucha"
		EscenarioArt.cargar(self, escenario)
		conectar_juego()
	else:
		mode = "preview"
		screen = "inicio"
	publicar_estado()


## Devuelve un id de escenario válido o el predeterminado.
func _normalizar_escenario(id: String) -> String:
	if EscenarioArt.ART_BY_ID.has(id):
		return id
	return EscenarioArt.DEFAULT_ID


## Datos mínimos de un luchador para la vista previa en menús.
func jugador_vista_previa(who: String, x: float, facing: int) -> Dictionary:
	return {
		"character": who, "x": x, "y": 390.0, "vx": 0.0, "vy": 0.0, "face": facing,
		"damage": 0, "stocks": 3, "attack": 0, "kind": "normal", "invincible": 0, "special_cd": 0,
	}


## El rival de vista previa es el otro personaje disponible.
func _sincronizar_plantilla_previa() -> void:
	players[0]["character"] = character
	players[1]["character"] = "zoro" if character == "luffy" else "luffy"


## Vuelve a la pantalla de título y limpia estado de red.
func go_inicio() -> void:
	EscenarioArt.liberar()
	FighterArt.liberar(self)
	screen = "inicio"
	mode = "preview"
	state = "preview"
	intent = "practice"
	code_focus = false
	joined = false
	connecting = false
	status_message = ""
	particles.clear()
	shake = 0
	_sincronizar_plantilla_previa()


## Abre la selección. next_intent: "practice" o "join".
func go_seleccion(next_intent: String) -> void:
	EscenarioArt.liberar()
	FighterArt.liberar(self)
	screen = "seleccion"
	intent = next_intent
	code_focus = next_intent == "join"
	if next_intent != "join":
		room_code = ""
	mode = "preview"
	state = "preview"


## Entra en combate y conecta con el servidor según la intención.
func go_lucha() -> void:
	screen = "lucha"
	mode = "join" if intent == "join" else "practice"
	joined = false
	connecting = false
	event_id = 0
	particles.clear()
	EscenarioArt.cargar(self, escenario)
	conectar_juego()


## Comandos del HTML padre (mute, input táctil, rematch…).
func _on_js_command(args: Array) -> void:
	if args.is_empty():
		return
	var command = JSON.parse_string(str(args[0]))
	if not command is Dictionary:
		return
	match command.get("action", ""):
		"mute":
			sound_enabled = bool(command.get("enabled", true))
		"rematch":
			enviar({"type": "rematch"})
		"input":
			touch_buttons = command.get("buttons", {})
		"character":
			if screen != "lucha":
				character = str(command.get("character", "luffy"))
				_sincronizar_plantilla_previa()
		"escenario", "arena":
			if screen != "lucha":
				escenario = _normalizar_escenario(str(command.get("escenario", command.get("arena", escenario))))
		"home":
			go_inicio()


## Abre el WebSocket hacia el worker PHP (tras leer /smashpiece/config si aplica).
func conectar_juego() -> void:
	state = "connecting"
	connecting = true
	var error := socket.connect_to_url(server_url)
	if error != OK:
		state = "error"
		status_message = "No se puede conectar con el servidor PHP (WS)."
		connecting = false


func enviar(data: Dictionary) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify(data))


func _process(delta: float) -> void:
	elapsed += delta
	if screen == "lucha" and mode != "preview":
		_procesar_red(delta)
	if screen == "lucha":
		_procesar_visuales_lucha(delta)
	bridge_timer += delta
	if bridge_timer > 0.2:
		bridge_timer = 0
		publicar_estado()
	queue_redraw()


## Poll del socket, envío de input a 30 Hz y detección de desconexión.
func _procesar_red(delta: float) -> void:
	socket.poll()
	var ready_state := socket.get_ready_state()
	if ready_state == WebSocketPeer.STATE_OPEN:
		if connecting:
			connecting = false
			enviar({"type": mode, "character": character, "code": room_code})
		while socket.get_available_packet_count() > 0:
			var packet = JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if packet is Dictionary:
				manejar_mensaje(packet)
		send_timer += delta
		if send_timer >= 1.0 / float(maxi(tick_hz, 1)):
			send_timer = 0
			enviar({
				"type": "input",
				"left": tecla_pulsada(KEY_A) or tecla_pulsada(KEY_LEFT) or touch_buttons.get("left", false),
				"right": tecla_pulsada(KEY_D) or tecla_pulsada(KEY_RIGHT) or touch_buttons.get("right", false),
				"jump": tecla_pulsada(KEY_W) or tecla_pulsada(KEY_UP) or tecla_pulsada(KEY_SPACE) or touch_buttons.get("jump", false),
				"down": tecla_pulsada(KEY_S) or tecla_pulsada(KEY_DOWN),
				"attack": tecla_pulsada(KEY_J) or touch_buttons.get("attack", false),
				"special": tecla_pulsada(KEY_K) or touch_buttons.get("special", false),
				"dash": tecla_pulsada(KEY_L) or tecla_pulsada(KEY_SHIFT) or touch_buttons.get("dash", false),
			})
		ping_timer += delta
		if ping_timer >= 2:
			ping_timer = 0
			enviar({"type": "ping", "time": Time.get_ticks_msec()})
	elif ready_state == WebSocketPeer.STATE_CLOSED and state != "error":
		state = "disconnected"
		status_message = "Conexión cerrada. Vuelve al menú para reconectar."
	if joined and state in ["playing", "waiting", "countdown"] and Time.get_ticks_msec() - last_snapshot_ms > 5000:
		state = "disconnected"
		status_message = "El servidor no responde. Vuelve al menú."


## Interpola posiciones y anima partículas / sacudida de cámara.
func _procesar_visuales_lucha(delta: float) -> void:
	for i in range(players.size()):
		var target := Vector2(float(players[i]["x"]), float(players[i]["y"]))
		if positions[i].distance_to(target) > 130:
			positions[i] = target
		else:
			positions[i] = positions[i].lerp(target, minf(1, delta * 23))
	for particle in particles:
		particle["life"] -= delta
		particle["p"] += particle["v"] * delta
		particle["v"].y += 220 * delta
	particles = particles.filter(func(p): return p["life"] > 0)
	shake = maxf(0, shake - delta * 28)


func tecla_pulsada(key: Key) -> bool:
	return focus_active and Input.is_physical_key_pressed(key)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focus_active = false
		touch_buttons.clear()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focus_active = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_manejar_clic(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if screen == "seleccion":
			PantallaSeleccion.manejar_tecla(self, event)
			if event.keycode == KEY_ESCAPE:
				go_inicio()
		elif screen == "lucha" and event.keycode == KEY_ESCAPE and state in ["error", "disconnected", "finished", "waiting"]:
			_cerrar_socket()
			go_inicio()


## Enruta clics a la pantalla activa.
func _manejar_clic(point: Vector2) -> void:
	match screen:
		"inicio":
			match PantallaInicio.clic_en(point):
				"combat":
					go_seleccion("practice")
				"join":
					go_seleccion("join")
		"seleccion":
			var action := PantallaSeleccion.clic_en(point, self)
			if action.begins_with("character:"):
				character = action.get_slice(":", 1)
				_sincronizar_plantilla_previa()
			elif action.begins_with("escenario:"):
				escenario = _normalizar_escenario(action.get_slice(":", 1))
			elif action == "code_focus":
				code_focus = true
			elif action == "back":
				go_inicio()
			elif action == "start":
				go_lucha()
			elif action != "":
				code_focus = false
		"lucha":
			pass


func _cerrar_socket() -> void:
	if socket.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		socket.close()


## Interpreta mensajes del servidor (snapshots, hits, errores…).
func manejar_mensaje(data: Dictionary) -> void:
	match str(data.get("type", "")):
		"joined":
			joined = true
			slot = int(data.get("slot", 0))
			room_code = str(data.get("code", ""))
			last_snapshot_ms = Time.get_ticks_msec()
		"snapshot":
			last_snapshot_ms = Time.get_ticks_msec()
			players = data["fighters"]
			state = str(data["state"])
			match_time = int(data["time"])
			countdown = int(data["countdown"])
			winner = int(data["winner"])
			var event = data.get("event")
			if event is Dictionary and int(event["id"]) != event_id:
				event_id = int(event["id"])
				if event["type"] == "hit":
					var point := Vector2(float(event["x"]), float(event["y"]))
					for i in range(14):
						var direction := Vector2.from_angle(float(i) / 14 * TAU)
						particles.append({"p": point, "v": direction * randf_range(70, 210), "life": randf_range(0.15, 0.4)})
					shake = 5 if event.get("special", false) else 2
					reproducir_tono(180, 0.07)
				elif event["type"] == "ko":
					shake = 9
					reproducir_tono(75, 0.25)
		"pong":
			latency = Time.get_ticks_msec() - int(data.get("time", Time.get_ticks_msec()))
		"error", "opponent_left":
			state = "error"
			status_message = str(data.get("message", "Error de conexión"))
		"notice":
			status_message = str(data.get("message", ""))
	publicar_estado()


## Notifica al HTML padre el estado actual (HUD externo).
func publicar_estado() -> void:
	if not OS.has_feature("web"):
		return
	var payload := JSON.stringify({
		"source": "grandline", "state": state, "room": room_code, "slot": slot,
		"players": players, "time": match_time, "countdown": countdown,
		"winner": winner, "ping": latency, "message": status_message, "loaded": true,
		"screen": screen, "escenario": escenario, "character": character,
	})
	JavaScriptBridge.eval("window.parent.postMessage(" + payload + ",location.origin)")


## Pitido procedural simple para hits / KO.
func reproducir_tono(hz: float, duration: float) -> void:
	if not sound_enabled:
		return
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_8_BITS
	audio.mix_rate = 11025
	var samples := PackedByteArray()
	var count: int = int(11025 * duration)
	samples.resize(count)
	for i in range(count):
		var wave: float = sin(float(i) * hz * TAU / 11025)
		var value: int = int(wave * 70 * (1.0 - float(i) / count))
		samples[i] = value & 255
	audio.data = samples
	sound_player.stream = audio
	sound_player.play()


func _draw() -> void:
	match screen:
		"inicio":
			PantallaInicio.pintar(self)
		"seleccion":
			PantallaSeleccion.pintar(self)
		"lucha":
			PantallaLucha.pintar(self)
