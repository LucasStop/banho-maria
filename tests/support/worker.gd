class_name Worker
extends RefCounted

## Robô que atende sozinho, só com os comandos de uma pessoa: anda, pega e usa.
## Serve às regras e à cena; não lê nada que a tela não mostre.

var spa: Spa
var id: int


func _init(in_spa: Spa, in_id: int) -> void:
	spa = in_spa
	id = in_id


## Decide o passo: devolve [andar, verbo ou -1, alvo, segurar usar].
func think() -> Array:
	var me: Person = spa.person_with(id)
	var held: Thing = spa.held_by(id)
	if spa.puddle_of(me).x >= 0:
		return [Vector2.ZERO, -1, Spa.NOTHING, true]
	var job: Array = _job(held)
	if job.is_empty():
		return [Vector2.ZERO, -1, Spa.NOTHING, false]
	var goal: Vector2i = job[0]
	var verb: int = job[1]
	var target: Vector2i = job[2]
	if FloorGrid.cell_at(me.pos) == goal:
		if target.x == Spa.Target.FLOOR:
			return [Vector2.ZERO, verb, target, false]
		if target in spa._targets(me, verb, 0.0):
			return [Vector2.ZERO, verb, target, false]
	var ahead: Vector2 = spa.grid.walk(me.pos, goal, 0.3)
	return [(ahead - me.pos) / 0.3, -1, Spa.NOTHING, false]


func _job(held: Thing) -> Array:
	return _empty_handed() if held == null else _carrying(held)


func _empty_handed() -> Array:
	for index: int in spa.rooms.size():
		var need: Room.Need = spa.rooms[index].need(spa.balance)
		if need == Room.Need.CLOSE_TAP:
			return _at_room(index, Spa.Verb.USE)
		if need == Room.Need.TOWEL:
			return _fetch(_clean_towel())
	for index: int in spa.rooms.size():
		var need: Room.Need = spa.rooms[index].need(spa.balance)
		if need in [Room.Need.EMPTY, Room.Need.OPEN_TAP]:
			return _at_room(index, Spa.Verb.USE)
		if need == Room.Need.SALTS:
			return _fetch(_of_kind(Thing.Kind.SALTS))
	for thing: Thing in spa.things:
		if thing.is_towel(Thing.State.USED) and thing.wait <= 0.0:
			return _fetch(thing)
	for thing: Thing in spa.things:
		if thing.is_towel(Thing.State.WASHED) and thing.wait <= 0.0:
			return _fetch(thing)
	if not spa.wet.is_empty():
		return _fetch(_of_kind(Thing.Kind.MOP))
	return []


func _carrying(held: Thing) -> Array:
	match held.kind:
		Thing.Kind.SALTS:
			for index: int in spa.rooms.size():
				if spa.rooms[index].need(spa.balance) == Room.Need.SALTS:
					return _at_room(index, Spa.Verb.USE)
			return _at_station(Station.Kind.COUNTER, held)
		Thing.Kind.MOP:
			if spa.wet.is_empty():
				return _at_station(Station.Kind.COUNTER, held)
			return [spa.wet.keys()[0], -1, Spa.NOTHING]
	match held.state:
		Thing.State.USED:
			return _at_station(Station.Kind.WASHER, held)
		Thing.State.WASHED:
			return _at_station(Station.Kind.LINE, held)
	for index: int in spa.rooms.size():
		if spa.rooms[index].wants_towel:
			return _at_room(index, Spa.Verb.GRAB)
	return _at_station(Station.Kind.SHELF, held)


func _at_room(index: int, verb: int) -> Array:
	return [spa.entry_of(spa.rooms[index]), verb, Vector2i(Spa.Target.ROOM, index)]


func _at_station(kind: Station.Kind, held: Thing) -> Array:
	for index: int in spa.stations.size():
		if spa.stations[index].kind == kind and spa._has_place(index, held):
			return [
				_beside(spa.stations[index].cells),
				Spa.Verb.GRAB,
				Vector2i(Spa.Target.STATION, index)
			]
	return []


func _fetch(thing: Thing) -> Array:
	if thing == null:
		return []
	match thing.place:
		Thing.Place.FLOOR:
			var cell: Vector2i = FloorGrid.cell_at(thing.pos)
			return [cell, Spa.Verb.GRAB, Vector2i(Spa.Target.THING, thing.id)]
		Thing.Place.STATION:
			return [
				_beside(spa.stations[thing.holder].cells),
				Spa.Verb.GRAB,
				Vector2i(Spa.Target.STATION, thing.holder)
			]
		Thing.Place.ROOM:
			return _at_room(thing.holder, Spa.Verb.GRAB)
	return []


func _clean_towel() -> Thing:
	for thing: Thing in spa.things:
		var is_loose: bool = thing.place != Thing.Place.HAND
		if thing.is_towel(Thing.State.CLEAN) and thing.wait <= 0.0 and is_loose:
			return thing
	return null


func _of_kind(kind: Thing.Kind) -> Thing:
	for thing: Thing in spa.things:
		if thing.kind == kind:
			return thing
	return null


## A casa aberta mais perto de onde se alcança uma destas.
func _beside(cells: Array[Vector2i]) -> Vector2i:
	var me: Vector2i = FloorGrid.cell_at(spa.person_with(id).pos)
	return spa.grid.nearest(
		me,
		func(at: Vector2i) -> bool:
			return cells.any(func(cell: Vector2i) -> bool: return (cell - at).length_squared() == 1)
	)
