class_name Arena
extends Node3D

## O spa na cena: desenha o estado de `Spa` com os modelos e liga as regras ao relógio da
## rede. Só quem hospeda chama `step_world`.

## Alguém deste computador apertou um botão que pede algo ao spa.
signal asked(verb: int, target: Vector2i)

const NEEDS: Dictionary[Room.Need, String] = {
	Room.Need.OPEN_TAP: "abrir a torneira",
	Room.Need.FILLING: "enchendo",
	Room.Need.CLOSE_TAP: "FECHAR a torneira",
	Room.Need.SALTS: "pôr os sais",
	Room.Need.READY: "pronta",
	Room.Need.BUSY: "em uso",
	Room.Need.EMPTY: "esvaziar",
	Room.Need.DRAINING: "esvaziando",
	Room.Need.ADD_WOOD: "pôr lenha",
	Room.Need.STEAM: "jogar água",
	Room.Need.SWEEP: "varrer a cinza",
	Room.Need.HEAT: "MAIS UM BALDE",
	Room.Need.WAKE: "ACORDAR",
}
const TASKS: PackedStringArray = ["lavanderia", "banheiras", "lenha", "limpeza"]
const SERVICES: PackedStringArray = ["banheira", "sauna", "massagem", "lama"]
const HABITS: PackedStringArray = [
	"", "seresteiro", "apressada", "friorento", "indecisa", "economista", "dorminhoco"
]
const STATIONS: PackedStringArray = ["tanque", "varal", "prateleira", "", "lenha", "balde"]
const TOWELS: PackedStringArray = ["toalha", "toalha_usada", "toalha_molhada"]
## Na ordem de `Thing.Kind`.
const TOOLS: PackedStringArray = ["", "sais", "pano", "lenha", "balde"]
## Na ordem de `Client.Habit`.
const CLIENTS: PackedStringArray = [
	"cliente", "seresteiro", "apressada", "friorento", "indecisa", "economista", "dorminhoco"
]
## O que só aparece no meio do dia.
const LATER: PackedStringArray = [
	"banheira", "agua", "espuma", "vapor", "sauna", "fogo", "cinza", "poca"
]
const WORKERS: PackedStringArray = ["ajudante", "pedreiro", "tapume", "material", "caixote"]
## Parte do que falta que se anda por passo, quando a rede corrige o lugar.
const CATCH_UP: float = 0.2
## Cliente e ajudante chegam 10 vezes por segundo; o desenho vai atrás nesta taxa.
const FOLLOW: float = 12.0
## Mais longe que isto é troca de lugar de propósito, como sentar.
const LEAP: float = 2.0
## Mais perto que isto do lugar certo, a pessoa está parada.
const NEAR: float = 0.03
## Altura do tampo de cada posto, na ordem de `Station.Kind`.
const TABLES: PackedFloat32Array = [0.8, 1.1, 0.8, 0.8, 0.72, 0.79]
const PILE: float = 0.24
## Do chão à mão, com os braços à frente.
const HAND: Vector2 = Vector2(0.55, 0.78)
const BENCH: float = -0.08
const TUB: float = 0.12

var spa: Spa
var players: Array[Player] = []
## Onde escrever por cima do spa. Nulo nos testes.
var notes: Notes
## Parado: atrás do menu, ou na pausa de quem joga sozinho.
var halted: bool = false

## Segura os modelos na memória: ler do disco no meio do dia atrasa o quadro.
var _kept: Array[Resource] = []
var _house: House
var _work: WorkView
var _puddles: Dictionary[Vector2i, Node3D] = {}
var _things: Dictionary[int, Node3D] = {}
var _helpers: Dictionary[int, Body] = {}
var _clients: Dictionary[int, Body] = {}
var _rooms: Array[RoomView] = []
var _noted_tick: int = 0
var _follow: float = 1.0
var _mark: MeshInstance3D = Blocks.box(Vector3(0.5, 0.06, 0.5), Color(1, 0.85, 0.2))


## `cousins` diz o primo de cada pessoa; quem não está nele recebe um pela ordem.
func _init(in_spa: Spa, cousins: Dictionary[int, int] = {}) -> void:
	name = "Arena"
	spa = in_spa
	for id: String in CLIENTS + TOWELS + TOOLS + LATER + WORKERS:
		if id != "":
			_kept.append(Models.scene(id))
	_house = House.new(spa.plan)
	add_child(_house)
	_work = WorkView.new(spa.plan)
	add_child(_work)
	for person: Person in spa.people:
		_add_body(person, cousins.get(person.id, free_cousin()))
	add_child(_mark)


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)
	NetworkTime.after_tick_loop.connect(_note_places)
	_draw()


func _on_tick(delta: float, _tick: int) -> void:
	if is_multiplayer_authority() and not halted:
		spa.step_world(delta)


func _note_places() -> void:
	# Um quadro lento roda vários passos de uma vez.
	var seconds: float = maxi(1, NetworkTime.tick - _noted_tick) * NetworkTime.ticktime
	_noted_tick = NetworkTime.tick
	for player: Player in players:
		player.note_place(seconds)


## Do lugar desenhado até o verdadeiro. O que passar da velocidade possível é correção
## da rede, e aparece aos poucos em vez de saltar. O estado já está certo.
static func ease_to(from: Vector2, to: Vector2, reach: float) -> Vector2:
	var far: float = from.distance_to(to)
	return from.move_toward(to, minf(far, reach + maxf(0.0, far - reach) * CATCH_UP))


## Quem chega com o dia aberto entra na hora, pela porta.
func add_player(id: int, cousin: int) -> void:
	if spa.person_with(id) == null:
		_add_body(spa.add_person(id), cousin)


## O primeiro primo que ninguém está usando.
func free_cousin() -> int:
	var taken: Array = players.map(func(player: Player) -> int: return player.cousin)
	for cousin: int in Player.COUSINS.size():
		if not taken.has(cousin):
			return cousin
	return 0


## Quem caiu da rede sai na hora, e o que carregava fica no chão.
func remove_player(id: int) -> void:
	for player: Player in players.duplicate():
		if player.person.id == id:
			spa.remove_person(id)
			players.erase(player)
			player.queue_free()


func _add_body(person: Person, cousin: int) -> void:
	var player: Player = Player.new(self, person, cousin)
	players.append(player)
	add_child(player)


## O toque vira pedido, com o alvo que estava marcado na tela.
func ask(player: Player, verb: int) -> void:
	var target: Vector2i = Reach.target_of(spa, player.person, verb)
	if verb == Spa.Verb.BUILD:
		# Tecla de depuração: outra banheira no terreno vazio mais perto. A tela vem depois.
		target = Vector2i(Room.Kind.BATH, Reach.plot_near(spa, player.person))
	asked.emit(verb, target)


func hire(task: int) -> void:
	asked.emit(Spa.Verb.HIRE, Vector2i(0, task))


func _process(delta: float) -> void:
	_follow = 1.0 - exp(-FOLLOW * delta)
	for player: Player in players:
		player.show_at(clampf(NetworkTime.tick_factor, 0.0, 1.0))
	_draw()


func _draw() -> void:
	_draw_floor()
	_draw_rooms()
	_draw_work()
	_draw_helpers()
	_draw_things()
	_draw_clients()
	_draw_mark()
	for station: Station in spa.stations:
		_say(FloorGrid.middle(station.cells[-1]), 0.9, STATIONS[station.kind], 14)


func _say(at: Vector2, height: float, text: String, size: int = 18) -> void:
	if notes != null:
		notes.say(Blocks.at(at, height), text, size)


func _draw_floor() -> void:
	for cell: Vector2i in _puddles.keys():
		if not spa.wet.has(cell):
			_puddles[cell].queue_free()
			_puddles.erase(cell)
	for cell: Vector2i in spa.wet:
		if not _puddles.has(cell):
			var turn: float = 90.0 * ((cell.x + cell.y) % 4)
			var at: Vector3 = Blocks.at(FloorGrid.middle(cell), 0.02)
			_puddles[cell] = Models.put(self, "poca", at, turn)


func _draw_rooms() -> void:
	for index: int in maxi(spa.rooms.size(), _rooms.size()):
		var room: Room = spa.rooms[index] if index < spa.rooms.size() else null
		if index == _rooms.size():
			_rooms.append(null)
		if _rooms[index] != null and (room == null or _rooms[index].kind != room.kind):
			_rooms[index].queue_free()
			_rooms[index] = null
		if room == null:
			continue
		if _rooms[index] == null:
			_rooms[index] = RoomView.new(room.kind)
			add_child(_rooms[index])
		var middle: Vector2 = FloorGrid.middle(spa.gear_of(room)[1])
		_rooms[index].position = Blocks.at(middle)
		_rooms[index].show_room(room, spa.balance)
		# A toalha quem pede é a pessoa, com a paciência ao lado.
		if not room.wants_towel:
			_say(middle, 1.7, NEEDS[room.need(spa.balance)])
	_rooms.resize(spa.rooms.size())
	_house.lay(spa.rooms)


func _draw_work() -> void:
	_work.show_work(spa.work_plot, spa.work_is_up)
	if spa.work_plot < 0:
		return
	var cells: Array = spa.plan.plot_cells(spa.work_plot)
	var middle: Vector2 = (FloorGrid.middle(cells[0]) + FloorGrid.middle(cells[-1])) / 2.0
	_say(middle, 1.3, "obra %d s" % ceili(spa.work_left))
	if not spa.work_is_up:
		var front: Vector2 = FloorGrid.middle(spa.plan.front_of(spa.work_plot))
		_say(front, 0.3, "libere aqui para a obra", 14)


func _draw_things() -> void:
	var piled: Dictionary[int, int] = {}
	for thing: Thing in spa.things:
		var is_towel: bool = thing.kind == Thing.Kind.TOWEL
		var id: String = TOWELS[thing.state] if is_towel else TOOLS[thing.kind]
		var node: Node3D = _things.get(thing.id)
		if node == null or node.get_meta("model") != id:
			if node != null:
				node.queue_free()
			node = Models.put(self, id, Vector3.ZERO)
			node.set_meta("model", id)
			_things[thing.id] = node
		node.visible = thing.place != Thing.Place.AWAY
		node.rotation.y = 0.0
		_place(node, thing, piled)


func _place(node: Node3D, thing: Thing, piled: Dictionary[int, int]) -> void:
	match thing.place:
		Thing.Place.FLOOR:
			node.position = Blocks.at(thing.pos, 0.03)
		Thing.Place.HAND:
			for player: Player in players:
				if player.person.id == thing.holder:
					_give(node, player.position, player.person.facing)
			for helper: Helper in spa.helpers:
				if helper.id == thing.holder:
					_give(node, _helpers[helper.id].position, helper.facing)
		Thing.Place.STATION:
			var station: Station = spa.stations[thing.holder]
			var order: int = piled.get(thing.holder, 0)
			piled[thing.holder] = order + 1
			# Uma pilha em cada casa do posto.
			var many: int = station.cells.size()
			var high: float = TABLES[station.kind] + PILE * floori(order / float(many))
			node.position = Blocks.at(FloorGrid.middle(station.cells[order % many]), high)
		Thing.Place.ROOM:
			node.position = _rooms[thing.holder].position + RoomView.PEG
		Thing.Place.CLIENT:
			var body: Body = _clients.get(thing.holder)
			if body != null:
				_give(node, body.position, Vector2(0, -1).rotated(-body.rotation.y))


func _give(node: Node3D, at: Vector3, way: Vector2) -> void:
	node.position = at + Blocks.at(way * HAND.x, HAND.y)
	node.rotation.y = atan2(-way.x, -way.y)


## Leva o corpo até o lugar certo. Devolve se ainda está andando.
func _follow_to(body: Body, to: Vector2, height: float) -> bool:
	var from: Vector2 = Vector2(body.position.x, body.position.z)
	var at: Vector2 = to if from.distance_to(to) > LEAP else from.lerp(to, _follow)
	body.position = Blocks.at(at, height)
	var is_moving: bool = from.distance_to(to) > NEAR
	if is_moving and from.distance_to(to) <= LEAP:
		body.look(to - from)
	return is_moving


func _draw_helpers() -> void:
	for helper: Helper in spa.helpers:
		if not _helpers.has(helper.id):
			_helpers[helper.id] = _new_body("ajudante")
		var body: Body = _helpers[helper.id]
		var is_moving: bool = _follow_to(body, helper.pos, 0.0)
		body.look(helper.facing)
		if helper.use:
			body.pose("use")
		elif spa.held_by(helper.id) != null:
			body.pose("carry" if is_moving else "hold")
		else:
			body.pose("walk" if is_moving else "idle")
		_say(helper.pos, 1.9, TASKS[helper.task], 14)


func _draw_clients() -> void:
	for id: int in _clients.keys():
		if spa.client_with(id) == null:
			_clients[id].queue_free()
			_clients.erase(id)
	for client: Client in spa.clients:
		if not _clients.has(client.id):
			_clients[client.id] = _new_body(CLIENTS[client.habit])
		_show_client(client, _clients[client.id])
		# Dentro da sala quem fala é ela, menos quando a pessoa canta.
		if client.phase != Client.Phase.BATHING or Habits.is_singing(spa, client):
			var line: String = " ".join([HABITS[client.habit], _wish_of(client)])
			_say(client.pos, 1.9, line.strip_edges())


func _show_client(client: Client, body: Body) -> void:
	var is_inside: bool = client.phase in [Client.Phase.BATHING, Client.Phase.WANTS_TOWEL]
	var is_bath: bool = is_inside and _rooms[client.room].kind == Room.Kind.BATH
	body.wear_robe(not is_bath)
	var is_seated: bool = is_inside or client.phase == Client.Phase.WAITING
	var height: float = TUB if is_bath else BENCH if is_seated else 0.0
	if _follow_to(body, client.pos, height):
		body.pose("angry" if client.is_angry else "walk")
	elif is_seated:
		body.look(Vector2.DOWN)
		body.pose("bathe" if is_bath else "sit")
	else:
		body.look(Vector2.DOWN)
		body.pose("angry" if client.is_angry else "cheer")


## O pedido em palavra e a paciência em número: a figura vem com a arte.
func _wish_of(client: Client) -> String:
	if client.phase == Client.Phase.LEAVING:
		if spa.first_in(Thing.Place.CLIENT, client.id) != null:
			return "LEVA A TOALHA"
		return "irritado!" if client.is_angry else "feliz"
	if Habits.is_singing(spa, client):
		return "canta"
	if client.phase == Client.Phase.WANTS_TOWEL:
		return "toalha %d" % ceili(client.patience)
	if client.phase == Client.Phase.WAITING:
		if Habits.is_in_doubt(client):
			return SERVICES[client.wants[0]] + "?"
		return "%s %d" % [SERVICES[client.wants[0]], ceili(client.patience)]
	return ""


## O que o botão de pegar ou de usar faria agora, para quem joga neste computador.
func _draw_mark() -> void:
	var me: Person = _local()
	_mark.visible = false
	if me == null:
		return
	var parts: PackedStringArray = []
	for verb: int in [Spa.Verb.GRAB, Spa.Verb.USE]:
		var target: Vector2i = Reach.target_of(spa, me, verb)
		if target.x in [Spa.Target.NONE, Spa.Target.FLOOR]:
			continue
		parts.append("E" if verb == Spa.Verb.GRAB else "Espaço")
		_mark.visible = true
		var height: float = 0.05 if target.x == Spa.Target.THING else 1.3
		_mark.position = Blocks.at(Reach.spot_of(spa, target, me), height)
	if Reach.puddle_of(spa, me).x >= 0 or Reach.labor_of(spa, me) >= 0:
		parts.append("segurar Espaço")
	_say(me.pos, 1.8, " / ".join(parts), 16)


func _local() -> Person:
	for player: Player in players:
		if player.input.is_multiplayer_authority():
			return player.person
	return null


func _new_body(id: String) -> Body:
	var body: Body = Body.new(id)
	# Longe de tudo, para aparecer já no lugar em vez de vir da origem.
	body.position = Vector3.ONE * -100.0
	add_child(body)
	return body
