class_name Spa
extends RefCounted

## O spa em jogo: pessoas, objetos, salas, clientes e o dia, sem cena nem rede.
## `step_person` pode ser repetido pela rede; `step_world` roda uma vez por passo e só
## em quem hospeda.

enum Phase { OPEN, CLOSING, DONE }
## `BUILD` leva no alvo o tipo da sala e o terreno.
enum Verb { GRAB, USE, BUILD }
## Tipo do alvo; o número que vem junto é o do objeto, do posto, da sala ou da pessoa.
enum Target { NONE, THING, STATION, ROOM, PERSON, FLOOR }

const NOTHING: Vector2i = Vector2i(Target.NONE, 0)
## Quanto olhar para um alvo vale, em metros, na escolha do mais perto.
const LOOK: float = 0.6
## Folga do alcance para pedido que veio pela rede, onde a posição já é outra.
const SLACK: float = 0.6
const PLOTS: int = 6
## Salas que já existem como regra; as outras entram com as histórias delas.
const BUILDABLE: Array[int] = [Room.Kind.BATH]
const PLAIN: PackedStringArray = [
	"day",
	"phase",
	"clock",
	"money",
	"earned",
	"served",
	"angry",
	"worst_spill",
	"next_client",
	"work_kind",
	"work_plot",
	"work_left",
	"work_is_up",
	"arrivals"
]

var balance: Balance
var plan: Plan
var grid: FloorGrid
var stations: Array[Station] = []

var people: Array[Person] = []
var things: Array[Thing] = []
var rooms: Array[Room] = []
var clients: Array[Client] = []
## Casas molhadas e quantos segundos de pano falta em cada uma.
var wet: Dictionary[Vector2i, float] = {}

var day: int = 0
var phase: int = Phase.DONE
## Segundos até fechar a porta ou, depois disso, até acabar o prazo.
var clock: float = 0.0
var money: int = 0
var earned: int = 0
var served: int = 0
var angry: int = 0
var worst_spill: int = 0
var next_client: int = 1
## A obra em andamento: terreno, ou -1 sem obra, e segundos de spa aberto que faltam.
var work_kind: int = 0
var work_plot: int = -1
var work_left: float = 0.0
## Falso enquanto há gente no lugar do material: a obra espera a casa vagar.
var work_is_up: bool = false
## Segundos que faltam para cada pessoa entrar, da próxima para a última.
var arrivals: Array[float] = []

## Pedidos desde o último passo: [pessoa, verbo, alvo]. Só valem em quem hospeda.
var asks: Array[Array] = []

var _porches: Array[Array] = []
var _gears: Array[Array] = []


func _init(in_balance: Balance, in_plan: Plan) -> void:
	balance = in_balance
	plan = in_plan
	stations = Station.all_in(plan)
	for plot: int in PLOTS:
		_porches.append(plan.porch_of(plot))
		_gears.append(plan.gear_of(plot))
	rooms.append(Room.new(Room.Kind.BATH, 0))
	refresh_grid()
	for _count: int in balance.towels:
		_add_thing(Thing.Kind.TOWEL).give(Thing.Place.STATION, _station_of(Station.Kind.SHELF))
	var counters: Array[int] = []
	for index: int in stations.size():
		if stations[index].kind == Station.Kind.COUNTER:
			counters.append(index)
	_add_thing(Thing.Kind.SALTS).give(Thing.Place.STATION, counters[0])
	_add_thing(Thing.Kind.MOP).give(Thing.Place.STATION, counters[1])


# Planta


func refresh_grid() -> void:
	grid = FloorGrid.new(plan.size())
	for letter: String in [".", "D"]:
		for cell: Vector2i in plan.cells_of(letter):
			grid.open(cell)
	for room: Room in rooms:
		for cell: Vector2i in _porches[room.plot]:
			grid.open(cell)
	if work_is_up:
		grid.open(plan.front_of(work_plot), false)


func door() -> Vector2i:
	return plan.cells_of("D")[0]


## A casa do corredor de onde se senta na recepção.
func desk() -> Vector2i:
	return door() + Vector2i.LEFT


## A casa por onde se entra na sala: a do meio da fileira da frente.
func entry_of(room: Room) -> Vector2i:
	return _porches[room.plot][1]


func gear_of(room: Room) -> Array:
	return _gears[room.plot]


# Pessoas


func add_person(id: int) -> Person:
	var person: Person = Person.new(id)
	person.pos = FloorGrid.middle(desk())
	people.append(person)
	return person


func remove_person(id: int) -> void:
	var person: Person = person_with(id)
	if person == null:
		return
	var thing: Thing = held_by(id)
	if thing != null:
		thing.drop(person.pos)
	people.erase(person)


func person_with(id: int) -> Person:
	for person: Person in people:
		if person.id == id:
			return person
	return null


func thing_with(id: int) -> Thing:
	for thing: Thing in things:
		if thing.id == id:
			return thing
	return null


func client_with(id: int) -> Client:
	for client: Client in clients:
		if client.id == id:
			return client
	return null


func held_by(person_id: int) -> Thing:
	return _first_in(Thing.Place.HAND, person_id)


func things_in(place: Thing.Place, holder: int) -> Array[Thing]:
	return things.filter(func(thing: Thing) -> bool: return thing.is_in(place, holder))


func _first_in(place: Thing.Place, holder: int) -> Thing:
	for thing: Thing in things:
		if thing.is_in(place, holder):
			return thing
	return null


# Alvos


## O alvo que o botão usaria agora, ou `NOTHING`.
func target_of(person: Person, verb: Verb) -> Vector2i:
	var best: Vector2i = NOTHING
	var best_score: float = INF
	for target: Vector2i in _targets(person, verb, 0.0):
		var way: Vector2 = spot_of(target, person) - person.pos
		var score: float = way.length() - LOOK * person.facing.dot(way.normalized())
		if score < best_score:
			best = target
			best_score = score
	if best == NOTHING and verb == Verb.GRAB and held_by(person.id) != null:
		return Vector2i(Target.FLOOR, 0)
	return best


## Onde desenhar o destaque de um alvo.
func spot_of(target: Vector2i, person: Person) -> Vector2:
	match target.x:
		Target.THING:
			return thing_with(target.y).pos
		Target.PERSON:
			return person_with(target.y).pos
		Target.STATION:
			return _closest(person.pos, stations[target.y].cells)
		Target.ROOM:
			return _closest(person.pos, gear_of(rooms[target.y]))
	return person.pos


func _closest(at: Vector2, cells: Array) -> Vector2:
	var best: Vector2i = cells[0]
	for cell: Vector2i in cells:
		if FloorGrid.gap(at, cell) < FloorGrid.gap(at, best):
			best = cell
	return FloorGrid.middle(best)


func _is_by(at: Vector2, cells: Array, slack: float) -> bool:
	return cells.any(
		func(cell: Vector2i) -> bool: return FloorGrid.gap(at, cell) <= balance.reach + slack
	)


func _targets(person: Person, verb: Verb, slack: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var held: Thing = held_by(person.id)
	for index: int in rooms.size():
		if not _is_by(person.pos, gear_of(rooms[index]), slack):
			continue
		if _room_answers(index, held, verb):
			found.append(Vector2i(Target.ROOM, index))
	if verb == Verb.USE:
		return found
	for index: int in stations.size():
		if not _is_by(person.pos, stations[index].cells, slack):
			continue
		if _ready_at(index) != null if held == null else _has_place(index, held):
			found.append(Vector2i(Target.STATION, index))
	var arm: float = balance.hand_reach + slack
	if held == null:
		for thing: Thing in things_in(Thing.Place.FLOOR, 0):
			if thing.pos.distance_to(person.pos) <= arm:
				found.append(Vector2i(Target.THING, thing.id))
		return found
	for other: Person in people:
		var is_near: bool = other.pos.distance_to(person.pos) <= arm
		if other != person and is_near and held_by(other.id) == null:
			found.append(Vector2i(Target.PERSON, other.id))
	return found


func _room_answers(index: int, held: Thing, verb: Verb) -> bool:
	var room: Room = rooms[index]
	if verb == Verb.USE:
		# Uma cópia responde, sem mexer na sala.
		var trial: Room = Room.new()
		trial.unpack(room.pack())
		return trial.use(held, balance)
	if held == null:
		return _first_in(Thing.Place.ROOM, index) != null
	return room.wants_towel and held.is_towel(Thing.State.CLEAN)


## O que dá para tirar de um posto agora.
func _ready_at(index: int) -> Thing:
	for thing: Thing in things_in(Thing.Place.STATION, index):
		if thing.wait <= 0.0:
			return thing
	return null


func _has_place(index: int, thing: Thing) -> bool:
	var station: Station = stations[index]
	var count: int = things_in(Thing.Place.STATION, index).size()
	return station.takes(thing) and count < station.room_for(balance)


func _station_of(kind: Station.Kind) -> int:
	return stations.find_custom(func(one: Station) -> bool: return one.kind == kind)


# Ações


## Faz o pedido se ainda valer: quem chegou primeiro fica com o objeto.
func act(id: int, verb: int, target: Vector2i) -> bool:
	var person: Person = person_with(id)
	if person == null:
		return false
	if verb == Verb.BUILD:
		return start_work(target.x, target.y)
	var held: Thing = held_by(id)
	if verb == Verb.GRAB and target.x == Target.FLOOR:
		if held == null:
			return false
		var ahead: Vector2 = person.pos + person.facing * 0.5
		held.drop(ahead if grid.is_open(FloorGrid.cell_at(ahead)) else person.pos)
		return true
	if verb not in Verb.values() or not target in _targets(person, verb, SLACK):
		return false
	if verb == Verb.USE:
		return rooms[target.y].use(held, balance)
	match target.x:
		Target.THING:
			thing_with(target.y).give(Thing.Place.HAND, id)
		Target.PERSON:
			held.give(Thing.Place.HAND, target.y)
		Target.STATION:
			_trade_with_station(id, held, target.y)
		Target.ROOM:
			if held == null:
				_first_in(Thing.Place.ROOM, target.y).give(Thing.Place.HAND, id)
			else:
				_deliver_towel(held, target.y)
	return true


func _trade_with_station(id: int, held: Thing, index: int) -> void:
	if held == null:
		_ready_at(index).give(Thing.Place.HAND, id)
		return
	held.give(Thing.Place.STATION, index)
	held.wait = stations[index].time_for(balance)


func _deliver_towel(towel: Thing, index: int) -> void:
	var room: Room = rooms[index]
	var client: Client = client_with(room.client)
	towel.give(Thing.Place.ROOM, index)
	towel.state = Thing.State.USED
	var price: int = balance.prices[room.kind]
	var pay: int = price + roundi(price * balance.tip * client.patience / balance.patience)
	money += pay
	earned += pay
	client.wants.pop_front()
	_leave_room(client)
	if client.wants.is_empty():
		served += 1
		client.phase = Client.Phase.LEAVING
	else:
		client.phase = Client.Phase.ARRIVING


func _leave_room(client: Client) -> void:
	var room: Room = rooms[client.room]
	client.pos = FloorGrid.middle(entry_of(room))
	client.room = -1
	room.client = 0
	room.wants_towel = false
	room.is_used = true


# Obra


func is_free(plot: int) -> bool:
	if plot < 0 or plot >= PLOTS or plot == work_plot:
		return false
	return not rooms.any(func(room: Room) -> bool: return room.plot == plot)


func can_build(kind: int, plot: int) -> bool:
	if work_plot >= 0 or not kind in BUILDABLE or not is_free(plot):
		return false
	return money >= balance.build_prices[kind]


## Paga na hora. O material só desce quando a casa em frente estiver vazia.
func start_work(kind: int, plot: int) -> bool:
	if not can_build(kind, plot):
		return false
	money -= balance.build_prices[kind]
	work_kind = kind
	work_plot = plot
	work_left = balance.build_seconds
	work_is_up = false
	return true


## O terreno vazio mais perto da pessoa, ou -1.
func plot_near(person: Person) -> int:
	var best: int = -1
	var best_gap: float = INF
	for plot: int in PLOTS:
		var gap: float = person.pos.distance_to(FloorGrid.middle(plan.front_of(plot)))
		if is_free(plot) and gap < best_gap:
			best = plot
			best_gap = gap
	return best


func _step_work(delta: float) -> void:
	if work_plot < 0 or phase != Phase.OPEN:
		return
	if not work_is_up:
		if _is_occupied(plan.front_of(work_plot)):
			return
		_drop_material(plan.front_of(work_plot))
	work_left = maxf(0.0, work_left - delta)
	if work_left > 0.0:
		return
	rooms.append(Room.new(work_kind, work_plot))
	for _count: int in balance.towels_per_room:
		_add_thing(Thing.Kind.TOWEL).give(Thing.Place.STATION, _station_of(Station.Kind.SHELF))
	work_plot = -1
	work_is_up = false
	refresh_grid()


func _is_occupied(cell: Vector2i) -> bool:
	for one: Packed in people + clients:
		if FloorGrid.gap(one.get("pos"), cell) < Person.HALF:
			return true
	return false


## Fecha a casa. O que estava no chão dela vai para a casa livre ao lado.
func _drop_material(cell: Vector2i) -> void:
	work_is_up = true
	wet.erase(cell)
	refresh_grid()
	for thing: Thing in things_in(Thing.Place.FLOOR, 0):
		if FloorGrid.cell_at(thing.pos) == cell:
			var beside: Vector2i = grid.nearest(cell, func(_at: Vector2i) -> bool: return true)
			thing.drop(FloorGrid.middle(beside))


# Dia


func start_day(in_day: int) -> void:
	day = in_day
	phase = Phase.OPEN
	clock = balance.seconds_on(day)
	earned = 0
	served = 0
	angry = 0
	worst_spill = 0
	clients.clear()
	arrivals.clear()
	var count: int = balance.clients_on(day, people.size())
	var span: float = clock - balance.first_arrival - balance.last_arrival
	for index: int in count:
		arrivals.append(balance.first_arrival + span * index / maxf(1.0, count - 1))


func step(delta: float) -> void:
	for person: Person in people:
		step_person(person, delta)
	step_world(delta)


func step_person(person: Person, delta: float) -> void:
	person.step(delta, self)


func step_world(delta: float) -> void:
	for ask: Array in asks:
		act(ask[0], ask[1], ask[2])
	asks.clear()
	_step_mops(delta)
	_step_things(delta)
	for room: Room in rooms:
		for _spill: int in room.step(delta, balance):
			_wet_near(entry_of(room))
	if phase == Phase.DONE:
		return
	_step_door(delta)
	_step_work(delta)
	for client: Client in clients.duplicate():
		_step_client(client, delta)
	_step_clock(delta)


func _step_things(delta: float) -> void:
	for thing: Thing in things:
		if thing.wait > 0.0:
			thing.wait -= delta
			if thing.wait <= 0.0:
				thing.wait = 0.0
				stations[thing.holder].finish(thing)


func _wet_near(cell: Vector2i) -> void:
	if wet.size() >= balance.spill_cells:
		return
	var spot: Vector2i = grid.nearest(cell, func(at: Vector2i) -> bool: return not wet.has(at))
	if grid.is_open(spot):
		wet[spot] = balance.mop_seconds
		worst_spill = maxi(worst_spill, wet.size())


## A casa molhada que a pessoa secaria agora, ou (-1, -1).
func puddle_of(person: Person) -> Vector2i:
	var held: Thing = held_by(person.id)
	var best: Vector2i = Vector2i(-1, -1)
	if held == null or held.kind != Thing.Kind.MOP:
		return best
	for cell: Vector2i in wet:
		var gap: float = FloorGrid.gap(person.pos, cell)
		if gap <= balance.reach and (best.x < 0 or gap < FloorGrid.gap(person.pos, best)):
			best = cell
	return best


func _step_mops(delta: float) -> void:
	for person: Person in people:
		var cell: Vector2i = puddle_of(person) if person.use else Vector2i(-1, -1)
		if cell.x < 0:
			continue
		wet[cell] -= delta
		if wet[cell] <= 0.0:
			wet.erase(cell)


func _step_door(delta: float) -> void:
	if phase != Phase.OPEN:
		return
	for index: int in arrivals.size():
		arrivals[index] -= delta
	while not arrivals.is_empty() and arrivals[0] <= 0.0:
		arrivals.pop_front()
		var client: Client = Client.new(next_client)
		next_client += 1
		client.pos = FloorGrid.middle(door())
		client.patience = balance.patience
		client.wants = _order_for(client.id)
		clients.append(client)


## Um ou dois serviços diferentes, entre as salas que existem.
func _order_for(number: int) -> Array[int]:
	var kinds: Array[int] = []
	for room: Room in rooms:
		if not room.kind in kinds:
			kinds.append(room.kind)
	var share: float = balance.services_on(day) - 1.0
	var is_double: bool = floori(number * share) > floori((number - 1) * share)
	var order: Array[int] = [kinds[number % kinds.size()]]
	if is_double and kinds.size() > 1:
		order.append(kinds[(number + 1) % kinds.size()])
	return order


func _step_client(client: Client, delta: float) -> void:
	if client.is_waiting() and phase == Phase.OPEN:
		client.patience = maxf(0.0, client.patience - delta)
		if client.patience <= 0.0:
			_storm_out(client)
			return
	match client.phase:
		Client.Phase.ARRIVING:
			if _walk_client(client, desk(), delta):
				client.phase = Client.Phase.WAITING
				client.pos = _free_seat()
		Client.Phase.WAITING:
			_call_client(client)
		Client.Phase.GOING:
			var room: Room = rooms[client.room]
			if _walk_client(client, entry_of(room), delta):
				client.phase = Client.Phase.BATHING
				client.pos = FloorGrid.middle(gear_of(room)[1])
				client.wait = balance.bath_seconds
				var relief: float = balance.patience * balance.relief
				client.patience = minf(balance.patience, client.patience + relief)
		Client.Phase.BATHING:
			client.wait = maxf(0.0, client.wait - delta)
			if client.wait <= 0.0:
				client.phase = Client.Phase.WANTS_TOWEL
				rooms[client.room].wants_towel = true
		Client.Phase.LEAVING:
			if _walk_client(client, door(), delta):
				clients.erase(client)


func _walk_client(client: Client, to: Vector2i, delta: float) -> bool:
	client.pos = grid.walk(client.pos, to, balance.client_speed * delta)
	return client.pos.is_equal_approx(FloorGrid.middle(to))


func _call_client(client: Client) -> void:
	for index: int in rooms.size():
		if rooms[index].kind == client.wants[0] and rooms[index].is_ready(balance):
			rooms[index].client = client.id
			client.room = index
			client.phase = Client.Phase.GOING
			client.pos = FloorGrid.middle(desk())
			return


func _free_seat() -> Vector2:
	var seats: PackedVector2Array = []
	for cell: Vector2i in plan.cells_of("R"):
		for side: float in [-0.3, 0.3]:
			seats.append(FloorGrid.middle(cell) + Vector2(side, 0))
	for seat: Vector2 in seats:
		if not clients.any(func(one: Client) -> bool: return one.pos.is_equal_approx(seat)):
			return seat
	return seats[-1]


## Sai sem pagar. A água da sala já foi usada, mas a toalha não chegou a ser.
func _storm_out(client: Client) -> void:
	if client.room >= 0:
		_leave_room(client)
	else:
		client.pos = FloorGrid.middle(desk())
	client.is_angry = true
	client.phase = Client.Phase.LEAVING
	angry += 1


func _step_clock(delta: float) -> void:
	clock = maxf(0.0, clock - delta)
	if phase == Phase.OPEN and clock <= 0.0:
		phase = Phase.CLOSING
		clock = balance.overtime
		arrivals.clear()
	elif phase == Phase.CLOSING and (clients.is_empty() or clock <= 0.0):
		# Quem sobrou depois do prazo conta como irritado.
		for client: Client in clients.duplicate():
			if client.phase != Client.Phase.LEAVING:
				_storm_out(client)
		clients.clear()
		phase = Phase.DONE


# Estado


func pack() -> Dictionary:
	var state: Dictionary = {"wet": wet.duplicate()}
	for field: String in PLAIN:
		var value: Variant = get(field)
		state[field] = value.duplicate() if value is Array else value
	for list: String in ["people", "things", "rooms", "clients"]:
		state[list] = get(list).map(func(one: Packed) -> Array: return one.pack())
	return state


## Só para estado que veio de `pack`, aqui ou em quem hospeda. Devolve falso, sem
## mexer em nada, se algo não tiver a forma esperada.
func unpack(state: Dictionary) -> bool:
	var lists: Dictionary[String, Array] = {}
	for list: String in ["people", "things", "rooms", "clients"]:
		if not state.get(list) is Array:
			return false
		lists[list] = []
		for values: Variant in state[list]:
			var one: Packed = _blank(list)
			if not values is Array or not one.unpack(values):
				return false
			lists[list].append(one)
	for field: String in PLAIN:
		if typeof(state.get(field)) != typeof(get(field)):
			return false
	if not state.get("wet") is Dictionary:
		return false
	for list: String in lists:
		(get(list) as Array).assign(lists[list])
	for field: String in PLAIN:
		if state[field] is Array:
			(get(field) as Array).assign(state[field])
		else:
			set(field, state[field])
	wet.assign(state["wet"])
	refresh_grid()
	return true


func _blank(list: String) -> Packed:
	match list:
		"people":
			return Person.new()
		"things":
			return Thing.new()
		"rooms":
			return Room.new()
	return Client.new()


func _add_thing(kind: Thing.Kind) -> Thing:
	var thing: Thing = Thing.new(things.size() + 1, kind)
	things.append(thing)
	return thing


## O que está errado com os objetos, ou "". Os testes perguntam a cada passo.
func problem() -> String:
	var ids: Dictionary[int, bool] = {}
	var towels: int = 0
	for thing: Thing in things:
		if ids.has(thing.id):
			return "objeto %d repetido" % thing.id
		ids[thing.id] = true
		towels += int(thing.kind == Thing.Kind.TOWEL)
		if not _has_owner(thing):
			return "objeto %d sem dono válido" % thing.id
	if towels != balance.towels + balance.towels_per_room * (rooms.size() - 1):
		return "%d toalhas" % towels
	for person: Person in people:
		if things_in(Thing.Place.HAND, person.id).size() > 1:
			return "pessoa %d com duas coisas" % person.id
	for index: int in stations.size():
		var count: int = things_in(Thing.Place.STATION, index).size()
		if count > stations[index].room_for(balance):
			return "posto %d cheio demais" % index
	return ""


func _has_owner(thing: Thing) -> bool:
	match thing.place:
		Thing.Place.HAND:
			return person_with(thing.holder) != null
		Thing.Place.STATION:
			return thing.holder < stations.size()
		Thing.Place.ROOM:
			return thing.holder < rooms.size()
	return grid.has_way(desk(), FloorGrid.cell_at(thing.pos))
