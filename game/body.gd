class_name Body
extends Node3D

## Uma pessoa na cena: o modelo, a pose e para onde olha.

const BLEND: float = 0.12

## O modelo, em `assets/models/`.
var who: String

## A máscara de lama. Só quem já foi à sala de lama tem uma.
var _mask: Node3D
var _player: AnimationPlayer
var _robes: Array[Node] = []


func _init(id: String) -> void:
	who = id
	var model: Node3D = Models.put(self, id, Vector3.ZERO, 0.0, Models.PEOPLE_LIGHT)
	_player = model.find_children("*", "AnimationPlayer", true, false)[0]
	_robes = model.find_children("robe*", "Node3D", true, false)


func pose(id: String) -> void:
	if _player.current_animation != id:
		_player.play(id, BLEND)


## A frente do modelo é o norte.
func look(way: Vector2) -> void:
	if not way.is_zero_approx():
		rotation.y = atan2(-way.x, -way.y)


## O roupão fica fora da água.
func wear_robe(is_on: bool) -> void:
	for robe: Node3D in _robes:
		robe.visible = is_on


func wear_mask(is_on: bool) -> void:
	if is_on and _mask == null:
		_mask = Models.put(find_child("head", true, false), "mascara", Vector3.ZERO)
	if _mask != null:
		_mask.visible = is_on


## De bruços ao longo da maca, com a cabeça à esquerda.
func lie() -> void:
	basis = Basis(Vector3.FORWARD, Vector3.LEFT, Vector3.UP)
