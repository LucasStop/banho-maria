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
	if Reach.puddle_of(spa, me).x >= 0:
		return [Vector2.ZERO, -1, Spa.NOTHING, true]
	var job: Array = _job(held)
	if job.is_empty():
		return [Vector2.ZERO, -1, Spa.NOTHING, false]
	var goal: Vector2i = job[0]
	var verb: int = job[1]
	var target: Vector2i = job[2]
	if Chores.is_there(spa, me, job):
		return [Vector2.ZERO, verb, target, false]
	var ahead: Vector2 = spa.grid.walk(me.pos, goal, 0.3)
	return [(ahead - me.pos) / 0.3, -1, Spa.NOTHING, false]


func _job(held: Thing) -> Array:
	return _empty_handed() if held == null else _carrying(held)


func _empty_handed() -> Array:
	for index: int in spa.rooms.size():
		var need: Room.Need = spa.rooms[index].need(spa.balance)
		if need == Room.Need.CLOSE_TAP:
			return Chores.at_room(spa, index, Spa.Verb.USE)
		if need == Room.Need.TOWEL:
			return Chores.fetch(spa, _me(), _loose_towel(Thing.State.CLEAN))
	for index: int in spa.rooms.size():
		var need: Room.Need = spa.rooms[index].need(spa.balance)
		if need in [Room.Need.EMPTY, Room.Need.OPEN_TAP]:
			return Chores.at_room(spa, index, Spa.Verb.USE)
		if need == Room.Need.SALTS:
			return Chores.fetch(spa, _me(), _of_kind(Thing.Kind.SALTS))
	for state: int in [Thing.State.USED, Thing.State.WASHED]:
		var towel: Thing = _loose_towel(state)
		if towel != null:
			return Chores.fetch(spa, _me(), towel)
	if not spa.wet.is_empty():
		return Chores.fetch(spa, _me(), _of_kind(Thing.Kind.MOP))
	return []


func _carrying(held: Thing) -> Array:
	match held.kind:
		Thing.Kind.SALTS:
			for index: int in spa.rooms.size():
				if spa.rooms[index].need(spa.balance) == Room.Need.SALTS:
					return Chores.at_room(spa, index, Spa.Verb.USE)
			return Chores.store(spa, _me(), Station.Kind.COUNTER, held)
		Thing.Kind.MOP:
			if spa.wet.is_empty():
				return Chores.store(spa, _me(), Station.Kind.COUNTER, held)
			return [spa.wet.keys()[0], -1, Spa.NOTHING]
	match held.state:
		Thing.State.USED:
			return Chores.store(spa, _me(), Station.Kind.WASHER, held)
		Thing.State.WASHED:
			return Chores.store(spa, _me(), Station.Kind.LINE, held)
	for index: int in spa.rooms.size():
		if spa.rooms[index].wants_towel:
			return Chores.at_room(spa, index, Spa.Verb.GRAB)
	return Chores.store(spa, _me(), Station.Kind.SHELF, held)


func _me() -> Person:
	return spa.person_with(id)


func _loose_towel(state: int) -> Thing:
	for thing: Thing in spa.things:
		var is_loose: bool = thing.place != Thing.Place.HAND
		if thing.is_towel(state) and thing.wait <= 0.0 and is_loose:
			return thing
	return null


func _of_kind(kind: Thing.Kind) -> Thing:
	for thing: Thing in spa.things:
		if thing.kind == kind:
			return thing
	return null
