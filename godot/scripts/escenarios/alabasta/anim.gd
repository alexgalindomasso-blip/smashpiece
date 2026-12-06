extends Node2D
## Animación de Alabasta: bandas de calor, banderas, arena y motas.

@export var label_region := "GRAND LINE  /  02"
@export var label_stage := "ALABASTA"

var _time := 0.0
var _ola_bases: Array[Vector2] = []
var _espuma_bases: Array[Vector2] = []
var _calor_bases: Array[Vector2] = []
var _bandera_bases: Array[Vector2] = []


func _ready() -> void:
	if has_node("Arena/Oleaje"):
		_cachear_bases($Arena/Oleaje, _ola_bases)
	_cachear_bases($Espuma, _espuma_bases)
	if has_node("Fondo/Calor"):
		_cachear_bases($Fondo/Calor, _calor_bases)
	if has_node("Estructura/Banderas"):
		_cachear_bases($Estructura/Banderas, _bandera_bases)


func _cachear_bases(parent: Node, into: Array[Vector2]) -> void:
	into.clear()
	for child in parent.get_children():
		if child is Node2D:
			into.append((child as Node2D).position)


func _process(delta: float) -> void:
	_time += delta
	if has_node("Fondo/Calor"):
		var kids := $Fondo/Calor.get_children()
		for i in range(mini(kids.size(), _calor_bases.size())):
			var node := kids[i] as Node2D
			if node:
				node.position.x = _calor_bases[i].x + sin(_time * 2.2 + i) * 4.0
	if has_node("Estructura/Banderas"):
		var flags := $Estructura/Banderas.get_children()
		for i in range(mini(flags.size(), _bandera_bases.size())):
			var node := flags[i] as Node2D
			if node:
				node.rotation = sin(_time * 3.0 + i) * 0.12
	if has_node("Arena/Oleaje"):
		_desplazar($Arena/Oleaje, _ola_bases, 1.5, 1040.0, -40.0)
	_desplazar($Espuma, _espuma_bases, 14.0, 980.0, 0.0)
	for i in range($Espuma.get_child_count()):
		var node := $Espuma.get_child(i) as Node2D
		if node and i < _espuma_bases.size():
			node.position.y = _espuma_bases[i].y + sin(_time + i) * 2.0


func _desplazar(parent: Node, bases: Array[Vector2], speed: float, wrap: float, origin: float) -> void:
	var kids := parent.get_children()
	for i in range(mini(kids.size(), bases.size())):
		var node := kids[i] as Node2D
		if node == null:
			continue
		var spd := speed + (i % 3)
		var x: float = fmod(bases[i].x - origin + _time * spd, wrap) + origin
		node.position = Vector2(x, bases[i].y)
