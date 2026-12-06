extends Node2D
## Animación de Skypiea: nubes, mar blanco, lianas, orbes y chispas.

@export var label_region := "SKYPIEA  /  03"
@export var label_stage := "UPPER YARD"

var _time := 0.0
var _nube_bases: Array[Vector2] = []
var _ola_bases: Array[Vector2] = []
var _espuma_bases: Array[Vector2] = []
var _orbe_bases: Array[Vector2] = []
var _liana_bases: Array[Vector2] = []


func _ready() -> void:
	_cachear_bases($Nubes, _nube_bases)
	if has_node("Mar/Oleaje"):
		_cachear_bases($Mar/Oleaje, _ola_bases)
	_cachear_bases($Espuma, _espuma_bases)
	if has_node("Estructura/Orbes"):
		_cachear_bases($Estructura/Orbes, _orbe_bases)
	if has_node("Estructura/Lianas"):
		_cachear_bases($Estructura/Lianas, _liana_bases)


func _cachear_bases(parent: Node, into: Array[Vector2]) -> void:
	into.clear()
	for child in parent.get_children():
		if child is Node2D:
			into.append((child as Node2D).position)


func _process(delta: float) -> void:
	_time += delta
	_desplazar($Nubes, _nube_bases, 1.4, 1190.0, -110.0)
	if has_node("Mar/Oleaje"):
		_desplazar($Mar/Oleaje, _ola_bases, 1.2, 1100.0, -50.0)
	if has_node("Estructura/Orbes"):
		var kids := $Estructura/Orbes.get_children()
		for i in range(mini(kids.size(), _orbe_bases.size())):
			var node := kids[i] as Node2D
			if node == null:
				continue
			var idx := i / 2
			node.position = _orbe_bases[i] + Vector2(
				sin(_time * 2.0 + idx) * 5.0,
				cos(_time * 1.8 + idx * 0.9) * 8.0
			)
	if has_node("Estructura/Lianas"):
		var vines := $Estructura/Lianas.get_children()
		for i in range(mini(vines.size(), _liana_bases.size())):
			var node := vines[i] as Node2D
			if node:
				node.position.x = _liana_bases[i].x + sin(_time * 1.5 + i * 0.35) * 3.0
	_desplazar($Espuma, _espuma_bases, 11.0, 960.0, 0.0)
	for i in range($Espuma.get_child_count()):
		var node := $Espuma.get_child(i) as Node2D
		if node and i < _espuma_bases.size():
			node.position.y = _espuma_bases[i].y + sin(_time * 2.0 + i) * 3.0


func _desplazar(parent: Node, bases: Array[Vector2], speed: float, wrap: float, origin: float) -> void:
	var kids := parent.get_children()
	for i in range(mini(kids.size(), bases.size())):
		var node := kids[i] as Node2D
		if node == null:
			continue
		var x: float = fmod(bases[i].x - origin + _time * speed, wrap) + origin
		node.position = Vector2(x, bases[i].y)
