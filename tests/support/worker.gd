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
	var tap: Array = _open_tap()
	if (tap.is_empty() and Reach.puddle_of(spa, me).x >= 0) or Reach.labor_of(spa, me) >= 0:
		return [Vector2.ZERO, -1, Spa.NOTHING, true]
	var job: Array = _job(held) if tap.is_empty() else tap
	if job.is_empty():
		return [Vector2.ZERO, -1, Spa.NOTHING, false]
	var goal: Vector2i = job[0]
	var verb: int = job[1]
	var target: Vector2i = job[2]
	if Chores.is_there(spa, me, job):
		return [Vector2.ZERO, verb, target, false]
	var ahead: Vector2 = spa.grid.walk(me.pos, goal, 0.3)
	return [(ahead - me.pos) / 0.3, -1, Spa.NOTHING, false]


## Fechar a torneira vem antes de tudo, com qualquer coisa na mão: enxugar com ela
## aberta não acaba nunca.
func _open_tap() -> Array:
	for index: int in spa.rooms.size():
		var room: Room = spa.rooms[index]
		if room.need(spa.balance) == Room.Need.CLOSE_TAP and not _is_taken(room):
			return Chores.at_room(spa, index, Spa.Verb.USE)
	return []


func _job(held: Thing) -> Array:
	return _empty_handed() if held == null else _carrying(held)


func _empty_handed() -> Array:
	for thing: Thing in spa.things:
		if thing.place == Thing.Place.CLIENT:
			return Chores.fetch(spa, _me(), thing)
	for index: int in spa.rooms.size():
		var job: Array = _hurry(index)
		if not job.is_empty():
			return job
	for index: int in spa.rooms.size():
		var job: Array = _prepare(index)
		if not job.is_empty():
			return job
	# Só pega toalha que tem para onde ir: de mão cheia, não esvaziaria o tanque.
	const NEXT: Dictionary[int, Station.Kind] = {
		Thing.State.WASHED: Station.Kind.LINE,
		Thing.State.USED: Station.Kind.WASHER,
	}
	for state: int in NEXT:
		var towel: Thing = _loose_towel(state)
		if towel != null and not Chores.store(spa, _me(), NEXT[state], towel).is_empty():
			return Chores.fetch(spa, _me(), towel)
	if not spa.wet.is_empty():
		return Chores.fetch(spa, _me(), Chores.loose(spa, Thing.Kind.MOP))
	return []


## O que não pode esperar: cliente sem toalha, cliente no frio.
func _hurry(index: int) -> Array:
	var room: Room = spa.rooms[index]
	if _is_taken(room):
		return []
	match room.need(spa.balance):
		Room.Need.WAKE:
			return Chores.at_room(spa, index, Spa.Verb.USE)
		Room.Need.HEAT, Room.Need.RINSE:
			return Chores.fetch(spa, _me(), Chores.loose(spa, Thing.Kind.BUCKET))
		Room.Need.ROSEMARY:
			return Chores.fetch(spa, _me(), Chores.loose(spa, Thing.Kind.ROSEMARY))
		Room.Need.LAVENDER:
			return Chores.fetch(spa, _me(), Chores.loose(spa, Thing.Kind.LAVENDER))
		Room.Need.RUB, Room.Need.SPREAD:
			return Chores.at_room(spa, index, -1)
		Room.Need.TOWEL:
			return Chores.fetch(spa, _me(), _loose_towel(Thing.State.CLEAN))
		Room.Need.ADD_WOOD when room.client != 0:
			return Chores.fetch(spa, _me(), Chores.loose(spa, Thing.Kind.WOOD))
	return []


func _prepare(index: int) -> Array:
	const TOOLS: Dictionary[Room.Need, Thing.Kind] = {
		Room.Need.SALTS: Thing.Kind.SALTS,
		Room.Need.ADD_WOOD: Thing.Kind.WOOD,
		Room.Need.STEAM: Thing.Kind.BUCKET,
		Room.Need.MUD: Thing.Kind.MUD,
	}
	if _is_taken(spa.rooms[index]):
		return []
	var need: Room.Need = spa.rooms[index].need(spa.balance)
	if need in [Room.Need.EMPTY, Room.Need.OPEN_TAP]:
		return Chores.at_room(spa, index, Spa.Verb.USE)
	if need in [Room.Need.SWEEP, Room.Need.SHEET, Room.Need.MIX, Room.Need.BASIN]:
		return Chores.at_room(spa, index, -1)
	return Chores.fetch(spa, _me(), Chores.loose(spa, TOOLS[need])) if need in TOOLS else []


func _carrying(held: Thing) -> Array:
	if held.kind == Thing.Kind.MOP:
		if spa.wet.is_empty():
			return Chores.store(spa, _me(), Station.Kind.COUNTER, held)
		return [spa.wet.keys()[0], -1, Spa.NOTHING]
	if held.kind != Thing.Kind.TOWEL:
		return _use_or_store(held)
	match held.state:
		Thing.State.USED:
			return Chores.store(spa, _me(), Station.Kind.WASHER, held)
		Thing.State.WASHED:
			return Chores.store(spa, _me(), Station.Kind.LINE, held)
	for index: int in spa.rooms.size():
		if spa.rooms[index].need(spa.balance) == Room.Need.TOWEL:
			return Chores.at_room(spa, index, Spa.Verb.GRAB)
	return Chores.store(spa, _me(), Station.Kind.SHELF, held)


func _use_or_store(held: Thing) -> Array:
	const NEEDS: Dictionary[int, Array] = {
		Thing.Kind.SALTS: [Room.Need.SALTS],
		Thing.Kind.WOOD: [Room.Need.ADD_WOOD],
		Thing.Kind.BUCKET: [Room.Need.HEAT, Room.Need.RINSE, Room.Need.STEAM],
		Thing.Kind.ROSEMARY: [Room.Need.ROSEMARY],
		Thing.Kind.LAVENDER: [Room.Need.LAVENDER],
		Thing.Kind.MUD: [Room.Need.MUD],
	}
	const HOMES: Dictionary[int, Station.Kind] = {
		Thing.Kind.WOOD: Station.Kind.WOODPILE,
		Thing.Kind.BUCKET: Station.Kind.WELL,
		Thing.Kind.MUD: Station.Kind.CLAY,
	}
	for need: Room.Need in NEEDS[held.kind]:
		for index: int in spa.rooms.size():
			if spa.rooms[index].need(spa.balance) == need:
				return Chores.at_room(spa, index, Spa.Verb.USE)
	return Chores.store(spa, _me(), HOMES.get(held.kind, Station.Kind.COUNTER), held)


## Outro robô já está na frente da sala. Sem isto, dois em passo igual abrem e fecham
## a mesma torneira para sempre.
func _is_taken(room: Room) -> bool:
	return spa.people.any(
		func(one: Person) -> bool:
			return one.id < id and FloorGrid.cell_at(one.pos) == spa.entry_of(room)
	)


func _me() -> Person:
	return spa.person_with(id)


func _loose_towel(state: int) -> Thing:
	for thing: Thing in spa.things:
		if thing.is_towel(state) and thing.wait <= 0.0 and thing.is_loose():
			return thing
	return null
