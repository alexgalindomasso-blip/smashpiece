extends RefCounted
## Gestiona luchadores como escenas 2D editables bajo el nodo "Luchadores".

const SCENES := {
	"luffy": preload("res://scripts/personajes/luffy/escena.tscn"),
	"zoro": preload("res://scripts/personajes/zoro/escena.tscn"),
}

const CONTAINER := "Luchadores"

static var _ids: Array[String] = []


## Asegura un contenedor con `count` instancias (reutiliza si el personaje no cambia).
static func sincronizar(
	parent: Node,
	players: Array,
	positions: Array,
	time: float,
	shake: Vector2 = Vector2.ZERO
) -> void:
	var box := _contenedor(parent)
	box.position = shake
	while box.get_child_count() < players.size():
		var idx := box.get_child_count()
		var who := str(players[idx].get("character", "luffy"))
		_crear(box, who)
		_ids.append(who)
	while box.get_child_count() > players.size():
		var last := box.get_child(box.get_child_count() - 1)
		box.remove_child(last)
		last.queue_free()
		if not _ids.is_empty():
			_ids.pop_back()

	for i in range(players.size()):
		var p: Dictionary = players[i]
		var who := str(p.get("character", "luffy"))
		if i >= _ids.size() or _ids[i] != who:
			_reemplazar(box, i, who)
			if i < _ids.size():
				_ids[i] = who
			else:
				_ids.append(who)
		var node: Node2D = box.get_child(i) as Node2D
		var alive: bool = int(p.get("stocks", 3)) > 0
		node.visible = alive
		if not alive:
			continue
		node.position = positions[i] if i < positions.size() else Vector2(float(p.get("x", 0)), float(p.get("y", 0)))
		var moving: bool = absf(float(p.get("vx", 0))) > 1.5
		var jumping: bool = not bool(p.get("grounded", true)) or float(p.get("vy", 0)) < -2.0
		var alpha: float = 0.4 if int(p.get("invincible", 0)) > 0 and int(time * 12) % 2 == 0 else 1.0
		if node.has_method("actualizar"):
			node.actualizar(
				int(p.get("face", 1)),
				time,
				moving,
				int(p.get("attack", 0)) > 0,
				str(p.get("kind", "")) == "special",
				jumping,
				alpha
			)


static func liberar(parent: Node) -> void:
	var box := parent.get_node_or_null(CONTAINER)
	if box:
		box.queue_free()
	_ids.clear()


## Vista previa en menús: dibuja la textura del sprite (sin instanciar escena).
static func pintar(
	canvas: Node2D,
	character: String,
	at: Vector2,
	facing: int,
	time: float,
	moving: bool,
	attacking: bool,
	special: bool,
	alpha: float = 1.0
) -> void:
	var path := "res://scripts/personajes/%s/sprite.png" % character
	if not ResourceLoader.exists(path):
		path = "res://scripts/personajes/luffy/sprite.png"
	var tex: Texture2D = load(path)
	if tex == null:
		return
	var bob_speed := 18.0 if moving else 3.0
	var bob_amt := 2.0 if moving else 0.6
	var bob := sin(time * bob_speed) * bob_amt
	canvas.draw_set_transform(at + Vector2(0, bob), 0, Vector2(float(facing) * 2.0, 2.0))
	canvas.draw_texture(tex, Vector2(-tex.get_width() * 0.5, -float(tex.get_height())), Color(1, 1, 1, alpha))
	canvas.draw_set_transform(Vector2.ZERO)
	if attacking:
		_pintar_vista_ataque(canvas, character, at, facing, special)


static func _pintar_vista_ataque(canvas: Node2D, character: String, at: Vector2, facing: int, special: bool) -> void:
	if character == "zoro":
		var reach: float = 85.0 if special else 50.0
		var center := at + Vector2(12 * facing, -31)
		canvas.draw_arc(center, reach, -1.4 if facing == 1 else 1.8, 1.4 if facing == 1 else 4.5, 16, Color("#b4eed5"), 7)
		canvas.draw_arc(center, reach - 8, -1.2 if facing == 1 else 2.0, 1.2 if facing == 1 else 4.3, 16, Color("#efffe0"), 3)
	else:
		var reach: float = 110.0 if special else 60.0
		var start := at + Vector2(4 * facing, -33)
		canvas.draw_line(start + Vector2(0, 4), start + Vector2(reach * facing, 4), Color("#8e5d46"), 11)
		canvas.draw_line(start, start + Vector2(reach * facing, 0), Color("#efb786"), 9)
		canvas.draw_rect(Rect2(start + Vector2(reach * facing - 7, -7), Vector2(14, 14)), Color("#f2c496"))


static func _contenedor(parent: Node) -> Node2D:
	var box := parent.get_node_or_null(CONTAINER) as Node2D
	if box == null:
		box = Node2D.new()
		box.name = CONTAINER
		box.z_index = 1
		parent.add_child(box)
		_ids.clear()
	return box


static func _crear(box: Node, who: String) -> Node2D:
	var packed: PackedScene = SCENES.get(who, SCENES["luffy"])
	var node: Node2D = packed.instantiate() as Node2D
	box.add_child(node)
	return node


static func _reemplazar(box: Node, index: int, who: String) -> void:
	var old := box.get_child(index)
	var node := _crear(box, who)
	box.move_child(node, index)
	box.remove_child(old)
	old.queue_free()
