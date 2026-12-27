class_name Reach
extends RefCounted

## O que uma pessoa alcança e o que cada botão faria agora. Só pergunta ao `Spa`.

## Quanto olhar para um alvo vale, em metros, na escolha do mais perto.
const LOOK: float = 0.6


## O alvo que o botão usaria agora, ou `Spa.NOTHING`.
static func target_of(spa: Spa, person: Person, verb: Spa.Verb) -> Vector2i:
	var best: Vector2i = Spa.NOTHING
	var best_score: float = INF
	for target: Vector2i in _targets(spa, person, verb, 0.0):
		var way: Vector2 = spot_of(spa, target, person) - person.pos
		var score: float = way.length() - LOOK * person.facing.dot(way.normalized())
		if score < best_score:
			best = target
			best_score = score
	if best == Spa.NOTHING and verb == Spa.Verb.GRAB and spa.held_by(person.id) != null:
		return Vector2i(Spa.Target.FLOOR, 0)
	return best


## Onde desenhar o destaque de um alvo.
static func spot_of(spa: Spa, target: Vector2i, person: Person) -> Vector2:
	match target.x:
		Spa.Target.THING:
			return spa.thing_with(target.y).pos
		Spa.Target.PERSON:
			return spa.person_with(target.y).pos
		Spa.Target.CLIENT:
			return spa.client_with(target.y).pos
		Spa.Target.STATION:
			return _closest(person.pos, spa.stations[target.y].cells)
		Spa.Target.ROOM:
			return _closest(person.pos, spa.gear_of(spa.rooms[target.y]))
	return person.pos


static func _closest(at: Vector2, cells: Array) -> Vector2:
	var best: Vector2i = cells[0]
	for cell: Vector2i in cells:
		if FloorGrid.gap(at, cell) < FloorGrid.gap(at, best):
			best = cell
	return FloorGrid.middle(best)


static func _is_by(spa: Spa, at: Vector2, cells: Array, slack: float) -> bool:
	return cells.any(
		func(cell: Vector2i) -> bool: return FloorGrid.gap(at, cell) <= spa.balance.reach + slack
	)


static func _targets(spa: Spa, person: Person, verb: Spa.Verb, slack: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var held: Thing = spa.held_by(person.id)
	for index: int in spa.rooms.size():
		if not _is_by(spa, person.pos, spa.gear_of(spa.rooms[index]), slack):
			continue
		if _room_answers(spa, index, held, verb):
			found.append(Vector2i(Spa.Target.ROOM, index))
	if verb == Spa.Verb.USE:
		return found
	for index: int in spa.stations.size():
		if not _is_by(spa, person.pos, spa.stations[index].cells, slack):
			continue
		if spa.ready_at(index) != null if held == null else spa.has_place(index, held):
			found.append(Vector2i(Spa.Target.STATION, index))
	var arm: float = spa.balance.hand_reach + slack
	if held == null:
		for thing: Thing in spa.things_in(Thing.Place.FLOOR, 0):
			if thing.pos.distance_to(person.pos) <= arm:
				found.append(Vector2i(Spa.Target.THING, thing.id))
		for client: Client in spa.clients:
			var has_towel: bool = spa.first_in(Thing.Place.CLIENT, client.id) != null
			if has_towel and client.pos.distance_to(person.pos) <= arm:
				found.append(Vector2i(Spa.Target.CLIENT, client.id))
		return found
	for other: Person in spa.people:
		var is_near: bool = other.pos.distance_to(person.pos) <= arm
		if other != person and is_near and spa.held_by(other.id) == null:
			found.append(Vector2i(Spa.Target.PERSON, other.id))
	return found


## Se o alvo está ao alcance e responde a este verbo.
static func has(spa: Spa, person: Person, verb: int, target: Vector2i, slack: float = 0.0) -> bool:
	return target in _targets(spa, person, verb, slack)


static func _room_answers(spa: Spa, index: int, held: Thing, verb: Spa.Verb) -> bool:
	var room: Room = spa.rooms[index]
	if verb == Spa.Verb.USE:
		# Uma cópia responde, sem mexer na sala.
		return room.copy().use(held, spa.balance)
	if held == null:
		return spa.first_in(Thing.Place.ROOM, index) != null
	return room.need(spa.balance) == Room.Need.TOWEL and held.is_towel(Thing.State.CLEAN)


## A casa molhada que a pessoa secaria agora, ou (-1, -1).
static func puddle_of(spa: Spa, person: Person) -> Vector2i:
	var held: Thing = spa.held_by(person.id)
	var best: Vector2i = Vector2i(-1, -1)
	if held == null or held.kind != Thing.Kind.MOP:
		return best
	for cell: Vector2i in spa.wet:
		var gap: float = FloorGrid.gap(person.pos, cell)
		if gap <= spa.balance.reach and (best.x < 0 or gap < FloorGrid.gap(person.pos, best)):
			best = cell
	return best


## A sala em que segurar Usar adiantaria algo agora, ou -1.
static func labor_of(spa: Spa, person: Person) -> int:
	var held: Thing = spa.held_by(person.id)
	for index: int in spa.rooms.size():
		var room: Room = spa.rooms[index]
		if _is_by(spa, person.pos, spa.gear_of(room), 0.0) and room.copy().labor(held, 0.0):
			return index
	return -1


## O terreno vazio mais perto da pessoa, ou -1.
static func plot_near(spa: Spa, person: Person) -> int:
	var best: int = -1
	var best_gap: float = INF
	for plot: int in Spa.PLOTS:
		var gap: float = person.pos.distance_to(FloorGrid.middle(spa.plan.front_of(plot)))
		if Works.is_free(spa, plot) and gap < best_gap:
			best = plot
			best_gap = gap
	return best
