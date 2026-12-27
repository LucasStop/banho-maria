class_name RoomView
extends Node3D

## Uma sala pronta na cena. A água e o fogo mostram quanto resta. A origem é o meio da
## fileira do equipamento.

## Altura da água com a banheira vazia e cheia.
const EMPTY: float = 0.42
const FULL: float = 0.74
## O colchão da maca e o fundo da bacia de lama.
const TABLE: Vector3 = Vector3(0, 0.82, 0)
const BASIN: Vector3 = Vector3(-1.53, 0.8, 0)
## Voltas por segundo da pá, enquanto alguém mistura.
const STIR: float = 1.2
const PUFFS: Array[Vector3] = [
	Vector3(-1.0, 1.7, 0.2), Vector3(0.9, 2.0, 0.0), Vector3(1.25, 1.3, 0.3)
]
## O cabide com o banquinho, onde a toalha usada espera.
const PEG: Vector3 = Vector3(1.88, 0.48, 0.34)

var kind: int

## Água, fogo, lençol ou lama.
var _level: Node3D
## Sais, ou o que o uso deixou: cinza, lençol usado, bacia suja.
var _extra: Node3D
## A coberta de quem está na maca.
var _cover: Node3D
var _steam: Array[Node3D] = []
var _is_stirred: bool = false
var _time: float = 0.0


func _init(in_kind: int) -> void:
	kind = in_kind
	if kind == Room.Kind.MASSAGE:
		Models.put(self, "maca", Vector3.ZERO)
		_level = Models.put(self, "lencol", TABLE)
		_extra = Models.put(self, "lencol_usado", TABLE)
		_cover = Models.put(self, "coberta", TABLE)
	elif kind == Room.Kind.MUD:
		Models.put(self, "lama_sala", Vector3.ZERO)
		_level = Models.put(self, "lama_bacia", BASIN)
		_extra = Models.put(self, "lama_suja", BASIN)
	elif kind == Room.Kind.SAUNA:
		Models.put(self, "sauna", Vector3.ZERO)
		_level = Models.put(self, "fogo", Vector3(-1.47, 0.22, 0.56))
		_extra = Models.put(self, "cinza", Vector3(-0.3, 0.13, 0.52))
	else:
		Models.put(self, "banheira", Vector3.ZERO)
		_level = Models.put(self, "agua", Vector3.ZERO)
		_extra = Models.put(self, "espuma", Vector3.UP * FULL)
	for at: Vector3 in PUFFS:
		var puff: Node3D = Models.put(self, "vapor", at)
		Models.make_steam(puff)
		_steam.append(puff)


func _process(delta: float) -> void:
	_time += delta
	if _is_stirred:
		_level.rotation.y += TAU * STIR * delta
	for index: int in _steam.size():
		_steam[index].position.y = PUFFS[index].y + 0.12 * sin(_time * 1.6 + index * 2.1)


func show_room(room: Room, balance: Balance) -> void:
	if room is Massage or room is Mud:
		var is_dirty: bool = room.is_used and room.client == 0
		_extra.visible = is_dirty
		_level.visible = not is_dirty if room is Massage else (room as Mud).has_mud
		_is_stirred = room is Mud and room.hands > 0.0 and not is_dirty
		if _cover != null:
			_cover.visible = room.is_inside
		_show_steam(false)
		return
	if room is Sauna:
		var sauna: Sauna = room
		_level.visible = sauna.fire > 0.0
		_level.scale.y = 0.4 + 0.8 * sauna.fire / balance.fire_most
		_extra.visible = sauna.is_used and sauna.client == 0
		_show_steam(sauna.is_steamy and sauna.fire > 0.0)
		return
	var bath: Bath = room
	_level.visible = bath.water > 0.0
	_level.position.y = lerpf(EMPTY, FULL, minf(1.0, bath.water / balance.fill_seconds))
	_extra.visible = bath.is_salted
	_extra.position.y = _level.position.y
	_show_steam(bath.water > 0.0 and bath.is_salted)


func _show_steam(is_on: bool) -> void:
	for puff: Node3D in _steam:
		puff.visible = is_on
