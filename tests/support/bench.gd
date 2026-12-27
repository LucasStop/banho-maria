class_name Bench
extends RefCounted

## Atalhos dos testes: um spa com os números do jogo, sem cena.

const STEP: float = 1.0 / 30.0


static func spa(people: int = 1, day: int = 0) -> Spa:
	var made: Spa = Spa.new(load("res://data/balance.tres"), load("res://data/plan.tres"))
	for id: int in range(1, people + 1):
		made.add_person(id)
	if day > 0:
		made.start_day(day)
	return made


## Um dia inteiro em poucos segundos, com 2 clientes sozinho, para prova em tempo real.
static func short_day(spa_in: Spa, seconds: float, day: int = 1) -> void:
	spa_in.balance = spa_in.balance.duplicate()
	spa_in.balance.minutes = [seconds / 60.0]
	spa_in.balance.clients = [2]
	spa_in.balance.last_arrival = seconds * 0.6
	spa_in.balance.overtime = seconds * 0.6
	spa_in.start_day(day)


## Uma sala pronta, com as toalhas que a obra traz.
static func add_room(spa_in: Spa, kind: int, plot: int) -> Room:
	var room: Room = Room.make(kind, plot)
	spa_in.rooms.append(room)
	spa_in.most_rooms += 1
	for _count: int in spa_in.balance.towels_per_room:
		var shelf: int = spa_in.station_of(Station.Kind.SHELF)
		spa_in.add_thing(Thing.Kind.TOWEL).give(Thing.Place.STATION, shelf)
	spa_in.refresh_grid()
	Works.supply(spa_in)
	return room


static func run(spa_in: Spa, seconds: float) -> void:
	for _step: int in roundi(seconds / STEP):
		spa_in.step(STEP)


static func put(spa_in: Spa, person: int, cell: Vector2i) -> void:
	spa_in.person_with(person).pos = FloorGrid.middle(cell)


static func thing(spa_in: Spa, kind: Thing.Kind) -> Thing:
	return spa_in.things.filter(func(one: Thing) -> bool: return one.kind == kind)[0]


## Põe este objeto na mão da pessoa 1. O que ela levava cai ali.
static func hold(spa_in: Spa, kind: int) -> void:
	var held: Thing = spa_in.held_by(1)
	if held != null and held.kind == kind:
		return
	if held != null:
		held.drop(spa_in.person_with(1).pos)
	thing(spa_in, kind).give(Thing.Place.HAND, 1)


static func use(spa_in: Spa, kind: int, target: Vector2i) -> bool:
	hold(spa_in, kind)
	return spa_in.act(1, Spa.Verb.USE, target)


static func hold_use(spa_in: Spa, seconds: float) -> void:
	spa_in.person_with(1).use = true
	run(spa_in, seconds)
	spa_in.person_with(1).use = false
	run(spa_in, STEP)


## O cliente 1 já dentro da sala, no começo do serviço.
static func enter(spa_in: Spa, index: int) -> Client:
	var room: Room = spa_in.rooms[index]
	var client: Client = Client.new(1)
	client.phase = Client.Phase.BATHING
	client.patience = 40.0
	client.wants = [room.kind]
	client.room = index
	client.wait = room.seconds(spa_in.balance)
	room.client = client.id
	room.is_inside = true
	spa_in.clients.append(client)
	return client


## Joga o dia com um robô por pessoa e devolve o primeiro problema, ou "".
static func play_day(spa_in: Spa, day: int, watch: Callable = Callable()) -> String:
	spa_in.start_day(day)
	var workers: Array[Worker] = []
	for person: Person in spa_in.people:
		workers.append(Worker.new(spa_in, person.id))
	while spa_in.phase != Spa.Phase.DONE:
		for worker: Worker in workers:
			follow(spa_in, worker)
		spa_in.step(STEP)
		var wrong: String = spa_in.problem()
		if wrong != "":
			return "%s, a %.1f s" % [wrong, spa_in.clock]
		if watch.is_valid():
			watch.call()
	return ""


static func follow(spa_in: Spa, worker: Worker) -> void:
	var plan: Array = worker.think()
	var person: Person = spa_in.person_with(worker.id)
	person.move = plan[0]
	person.use = plan[3]
	if plan[1] >= 0:
		spa_in.asks.append([worker.id, plan[1], plan[2]])
