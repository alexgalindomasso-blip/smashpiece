extends RefCounted
## Carga y cambia escenarios como escenas hijas editables en el editor 2D.
## Se montan en un CanvasLayer(-1) para quedar detrás del dibujo de luchadores.

const DEFAULT_ID := "thousand_sunny"

const SCENES := {
	"thousand_sunny": preload("res://scripts/escenarios/thousand_sunny/escena.tscn"),
	"alabasta": preload("res://scripts/escenarios/alabasta/escena.tscn"),
	"skypiea": preload("res://scripts/escenarios/skypiea/escena.tscn"),
}

## Compatibilidad con main._normalizar_escenario (antes ART_BY_ID).
const ART_BY_ID := SCENES

const LABELS := {
	"thousand_sunny": {"region": "EAST BLUE  /  01", "stage": "THOUSAND SUNNY"},
	"alabasta": {"region": "GRAND LINE  /  02", "stage": "ALABASTA"},
	"skypiea": {"region": "SKYPIEA  /  03", "stage": "UPPER YARD"},
}

const NODE_NAME := "EscenarioActivo"

static var _layer: CanvasLayer = null
static var _instance: Node2D = null
static var _current_id: String = ""


## Instancia el escenario bajo parent (o lo sustituye si ya hay uno).
static func cargar(parent: Node, id: String) -> Node2D:
	cambiar(parent, id)
	return _instance


## Libera el escenario actual e instancia el nuevo.
static func cambiar(parent: Node, id: String) -> void:
	if id == _current_id and is_instance_valid(_instance) and is_instance_valid(_layer) and _layer.get_parent() == parent:
		mostrar(true)
		return
	liberar()
	var packed: PackedScene = SCENES.get(id, SCENES[DEFAULT_ID])
	_layer = CanvasLayer.new()
	_layer.name = NODE_NAME
	_layer.layer = -1
	_instance = packed.instantiate() as Node2D
	_layer.add_child(_instance)
	parent.add_child(_layer)
	_current_id = id if SCENES.has(id) else DEFAULT_ID


static func liberar() -> void:
	if is_instance_valid(_layer):
		_layer.queue_free()
	_layer = null
	_instance = null
	_current_id = ""


static func mostrar(visible: bool) -> void:
	if is_instance_valid(_layer):
		_layer.visible = visible


static func aplicar_shake(offset: Vector2) -> void:
	if is_instance_valid(_instance):
		_instance.position = offset


static func etiquetas(scenario: String) -> Dictionary:
	return LABELS.get(scenario, LABELS[DEFAULT_ID]).duplicate()


static func ids() -> Array:
	return SCENES.keys()


static func instancia() -> Node2D:
	return _instance if is_instance_valid(_instance) else null
