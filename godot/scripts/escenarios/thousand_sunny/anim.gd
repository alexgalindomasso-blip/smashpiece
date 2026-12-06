extends Node2D
## Animación del Thousand Sunny: nubes, oleaje, banderín y espuma.
## Edita la escena.tscn hermana en el editor 2D; este script solo mueve nodos.

@export var label_region := "EAST BLUE  /  01"
@export var label_stage := "THOUSAND SUNNY"

var _time := 0.0
var _nube_bases: Array[Vector2] = []
var _ola_bases: Array[Vector2] = []
var _espuma_bases: Array[Vector2] = []


func _ready() -> void:
	_cachear_bases($Nubes, _nube_bases)
	if has_node("Mar/Oleaje"):
		_cachear_bases($Mar/Oleaje, _ola_bases)
	_cachear_bases($Espuma, _espuma_bases)


func _cachear_bases(parent: Node, into: Array[Vector2]) -> void:
	into.clear()
	for child in parent.get_children():
		if child is Node2D:
			into.append((child as Node2D).position)


func _process(delta: float) -> void:
	_time += delta
	_desplazar_hijos($Nubes, _nube_bases, 2.0, 1190.0, -110.0)
	if has_node("Mar/Oleaje"):
		_desplazar_hijos($Mar/Oleaje, _ola_bases, 3.0, 1030.0, -30.0, true)
	_desplazar_hijos($Espuma, _espuma_bases, 9.0, 1000.0, 0.0)
	if has_node("Estructura/Banderin"):
		var tip: Node2D = $Estructura/Banderin
		tip.rotation = sin(_time * 2.0) * 0.08


func _desplazar_hijos(
	parent: Node,
	bases: Array[Vector2],
	speed: float,
	wrap: float,
	origin: float,
	vary_speed: bool = false
) -> void:
	var kids := parent.get_children()
	for i in range(mini(kids.size(), bases.size())):
		var node := kids[i] as Node2D
		if node == null:
			continue
		var spd := speed + (i % 4) if vary_speed else speed
		var x: float = fmod(bases[i].x - origin + _time * spd, wrap) + origin
		node.position = Vector2(x, bases[i].y)
