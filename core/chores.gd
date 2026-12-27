class_name Chores
extends RefCounted

## Caminhos até uma tarefa, para quem anda sozinho: os ajudantes e o robô dos testes.
## Uma tarefa é [casa onde ficar, verbo ou -1, alvo]; vazia quando não dá para fazer.


static func at_room(spa: Spa, index: int, verb: int) -> Array:
	return [spa.entry_of(spa.rooms[index]), verb, Vector2i(Spa.Target.ROOM, index)]


## Guardar o que está na mão no primeiro posto deste tipo com lugar.
static func store(spa: Spa, me: Person, kind: Station.Kind, held: Thing) -> Array:
	for index: int in spa.stations.size():
		if spa.stations[index].kind == kind and spa.has_place(index, held):
			return _at_station(spa, me, index)
	return []


static func fetch(spa: Spa, me: Person, thing: Thing) -> Array:
	if thing == null:
		return []
	match thing.place:
		Thing.Place.FLOOR:
			var target: Vector2i = Vector2i(Spa.Target.THING, thing.id)
			return [FloorGrid.cell_at(thing.pos), Spa.Verb.GRAB, target]
		Thing.Place.STATION:
			return _at_station(spa, me, thing.holder)
		Thing.Place.ROOM:
			return at_room(spa, thing.holder, Spa.Verb.GRAB)
		Thing.Place.CLIENT:
			var cell: Vector2i = FloorGrid.cell_at(spa.client_with(thing.holder).pos)
			return [cell, Spa.Verb.GRAB, Vector2i(Spa.Target.CLIENT, thing.holder)]
	return []


## O primeiro objeto deste tipo que ninguém está segurando, ou nulo.
static func loose(spa: Spa, kind: Thing.Kind) -> Thing:
	for thing: Thing in spa.things:
		if thing.kind == kind and thing.is_loose():
			return thing
	return null


## Se já dá para fazer a tarefa daqui.
static func is_there(spa: Spa, me: Person, job: Array) -> bool:
	if job[1] < 0 or FloorGrid.cell_at(me.pos) != job[0]:
		return false
	return Reach.has(spa, me, job[1], job[2])


static func _at_station(spa: Spa, me: Person, index: int) -> Array:
	var cells: Array[Vector2i] = spa.stations[index].cells
	var beside: Vector2i = spa.grid.nearest(
		FloorGrid.cell_at(me.pos),
		func(at: Vector2i) -> bool:
			return cells.any(func(cell: Vector2i) -> bool: return (cell - at).length_squared() == 1)
	)
	return [beside, Spa.Verb.GRAB, Vector2i(Spa.Target.STATION, index)]
