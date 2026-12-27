class_name Works
extends RefCounted

## A obra com o spa aberto: escolher, esperar o lugar do material, terminar e demolir.

const BUILDABLE: Array[int] = [Room.Kind.BATH, Room.Kind.SAUNA, Room.Kind.MASSAGE, Room.Kind.MUD]


static func is_free(spa: Spa, plot: int) -> bool:
	return plot >= 0 and plot < Spa.PLOTS and plot != spa.work_plot and room_at(spa, plot) < 0


## A sala deste terreno, ou -1.
static func room_at(spa: Spa, plot: int) -> int:
	return spa.rooms.find_custom(func(room: Room) -> bool: return room.plot == plot)


## A banheira se constrói desde o começo; cada parcela paga abre a sala seguinte.
static func is_unlocked(spa: Spa, kind: int) -> bool:
	return kind in BUILDABLE and spa.paid >= kind


static func can_build(spa: Spa, kind: int, plot: int) -> bool:
	if spa.work_plot >= 0 or not is_unlocked(spa, kind) or not is_free(spa, plot):
		return false
	return spa.money >= spa.balance.build_prices[kind]


## Paga na hora. O material só desce quando a casa em frente estiver vazia.
static func start(spa: Spa, kind: int, plot: int) -> bool:
	if not can_build(spa, kind, plot):
		return false
	spa.money -= spa.balance.build_prices[kind]
	spa.work_kind = kind
	spa.work_plot = plot
	spa.work_left = spa.balance.build_seconds
	spa.work_is_up = false
	return true


static func step(spa: Spa, delta: float) -> void:
	if spa.work_plot < 0 or spa.phase != Spa.Phase.OPEN:
		return
	if not spa.work_is_up:
		var front: Vector2i = spa.plan.front_of(spa.work_plot)
		if is_occupied(spa, front):
			return
		spa.work_is_up = true
		_clear(spa, [front])
	spa.work_left = maxf(0.0, spa.work_left - delta)
	if spa.work_left > 0.0:
		return
	spa.rooms.append(Room.make(spa.work_kind, spa.work_plot))
	if spa.rooms.size() > spa.most_rooms:
		spa.most_rooms = spa.rooms.size()
		var shelf: int = spa.station_of(Station.Kind.SHELF)
		for _count: int in spa.balance.towels_per_room:
			spa.add_thing(Thing.Kind.TOWEL).give(Thing.Place.STATION, shelf)
	spa.work_plot = -1
	spa.work_is_up = false
	spa.refresh_grid()
	supply(spa)


## Os óleos chegam com a primeira massagem e a lama, com a primeira sala dela.
static func supply(spa: Spa) -> void:
	var wanted: Dictionary[Thing.Kind, int] = {}
	if Room.Kind.MASSAGE in spa.kinds():
		wanted = {Thing.Kind.ROSEMARY: 1, Thing.Kind.LAVENDER: 1}
	if Room.Kind.MUD in spa.kinds():
		wanted[Thing.Kind.MUD] = spa.balance.clays
	for kind: Thing.Kind in wanted:
		if spa.things.any(func(one: Thing) -> bool: return one.kind == kind):
			continue
		for _count: int in wanted[kind]:
			store(spa, spa.add_thing(kind))


## Põe no lugar de costume ou, com ele ocupado, em outro balcão ou na porta.
static func store(spa: Spa, thing: Thing) -> void:
	const HOMES: Dictionary[int, Station.Kind] = {
		Thing.Kind.TOWEL: Station.Kind.SHELF,
		Thing.Kind.BUCKET: Station.Kind.WELL,
		Thing.Kind.WOOD: Station.Kind.WOODPILE,
		Thing.Kind.MUD: Station.Kind.CLAY,
	}
	# Um balcão para cada, nesta ordem.
	const JARS: Array[Thing.Kind] = [
		Thing.Kind.SALTS, Thing.Kind.ROSEMARY, Thing.Kind.LAVENDER, Thing.Kind.MOP
	]
	if thing.kind in HOMES:
		thing.give(Thing.Place.STATION, spa.station_of(HOMES[thing.kind]))
		return
	var first: int = spa.station_of(Station.Kind.COUNTER)
	var turn: int = JARS.find(thing.kind)
	for step_on: int in JARS.size():
		var index: int = first + (turn + step_on) % JARS.size()
		if spa.has_place(index, thing):
			thing.give(Thing.Place.STATION, index)
			return
	thing.drop(FloorGrid.middle(spa.desk()))


static func is_occupied(spa: Spa, cell: Vector2i) -> bool:
	for one: Packed in spa.people + spa.clients + spa.helpers:
		if FloorGrid.gap(one.get("pos"), cell) < Person.HALF:
			return true
	return false


## Nunca com cliente dentro ou a caminho, nem a última sala.
static func can_demolish(spa: Spa, plot: int) -> bool:
	var index: int = room_at(spa, plot)
	return index >= 0 and spa.rooms.size() > 1 and spa.rooms[index].client == 0


static func refund(spa: Spa, kind: int) -> int:
	return spa.balance.build_prices[kind] / 2


## Devolve metade do preço. O que estava na sala vai para o corredor em frente.
static func demolish(spa: Spa, plot: int) -> bool:
	if not can_demolish(spa, plot):
		return false
	var index: int = room_at(spa, plot)
	var kind: int = spa.rooms[index].kind
	for thing: Thing in spa.things:
		if thing.place != Thing.Place.ROOM or thing.holder < index:
			continue
		if thing.holder == index:
			thing.drop(FloorGrid.middle(spa.plan.front_of(plot)))
		else:
			thing.holder -= 1
	spa.rooms.remove_at(index)
	_clear(spa, spa.plan.porch_of(plot))
	for client: Client in spa.clients:
		client.room -= int(client.room > index)
		if not kind in spa.kinds():
			# Quem queria a sala que sumiu aceita outra, em vez de esperar para sempre.
			client.wants.assign(
				client.wants.map(
					func(want: int) -> int: return spa.rooms[0].kind if want == kind else want
				)
			)
	spa.money += refund(spa, kind)
	return true


## Fecha estas casas. O que estava no chão delas vai para a casa livre ao lado.
static func _clear(spa: Spa, cells: Array[Vector2i]) -> void:
	spa.refresh_grid()
	for cell: Vector2i in cells:
		spa.wet.erase(cell)
	for thing: Thing in spa.things_in(Thing.Place.FLOOR, 0):
		var cell: Vector2i = FloorGrid.cell_at(thing.pos)
		if cell in cells:
			var beside: Vector2i = spa.grid.nearest(cell, func(_at: Vector2i) -> bool: return true)
			thing.drop(FloorGrid.middle(beside))
