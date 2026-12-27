class_name Arena
extends Node3D

## O spa na cena: desenha o estado de `Spa` em blocos e liga as regras ao relógio da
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
const HELPER_COLOR: Color = Color(0.4, 0.55, 0.8)
const SERVICES: PackedStringArray = ["banheira", "sauna", "massagem", "lama"]
const HABITS: PackedStringArray = [
	"", "seresteiro", "apressada", "friorento", "indecisa", "economista", "dorminhoco"
]
const STATIONS: PackedStringArray = ["tanque", "varal", "prateleira", "", "lenha", "balde"]
const TOWELS: Array[Color] = [Color.WHITE, Color(0.55, 0.42, 0.3), Color(0.45, 0.65, 0.85)]
const TOOLS: Dictionary[int, Color] = {
	Thing.Kind.SALTS: Color(0.85, 0.45, 0.65),
	Thing.Kind.MOP: Color(0.35, 0.7, 0.55),
	Thing.Kind.WOOD: Color(0.55, 0.35, 0.2),
	Thing.Kind.BUCKET: Color(0.3, 0.5, 0.75),
}
const FLOOR_COLOR: Color = Color(0.62, 0.62, 0.62)
const SOLID_COLOR: Color = Color(0.42, 0.42, 0.42)
const WET_COLOR: Color = Color(0.45, 0.68, 0.85)
const FIRE_COLOR: Color = Color(0.95, 0.5, 0.2)
const WORK_COLOR: Color = Color(0.88, 0.62, 0.3)
## Parte do que falta que se anda por passo, quando a rede corrige o lugar.
const CATCH_UP: float = 0.2
## Cliente e ajudante chegam 10 vezes por segundo; o desenho vai atrás nesta taxa.
const FOLLOW: float = 12.0
## Mais longe que isto é troca de lugar de propósito, como sentar.
const LEAP: float = 2.0
const TABLE: float = 0.8

var spa: Spa
var players: Array[Player] = []
## Onde escrever por cima do spa. Nulo nos testes.
var notes: Notes

var _tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var _things: Dictionary[int, MeshInstance3D] = {}
var _helpers: Dictionary[int, Node3D] = {}
var _clients: Dictionary[int, Node3D] = {}
var _waters: Array[MeshInstance3D] = []
var _fence: MeshInstance3D = Blocks.box(Vector3(4.3, 1.0, 2.8), WORK_COLOR)
var _material: MeshInstance3D = Blocks.box(Vector3(1.3, 0.9, 1.3), WORK_COLOR)
var _noted_tick: int = 0
var _follow: float = 1.0
var _mark: MeshInstance3D = Blocks.box(Vector3(0.5, 0.06, 0.5), Color(1, 0.85, 0.2))


func _init(in_spa: Spa) -> void:
	name = "Arena"
	spa = in_spa
	_add_floor()
	_add_stations()
	for person: Person in spa.people:
		var player: Player = Player.new(self, person, players.size())
		players.append(player)
		add_child(player)
	add_child(_mark)
	add_child(_fence)
	add_child(_material)


func _ready() -> void:
	NetworkTime.on_tick.connect(_on_tick)
	NetworkTime.after_tick_loop.connect(_note_places)
	_draw()


func _on_tick(delta: float, _tick: int) -> void:
	if is_multiplayer_authority():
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


## Quem caiu da rede sai na hora, e o que carregava fica no chão.
func remove_player(id: int) -> void:
	for player: Player in players.duplicate():
		if player.person.id == id:
			spa.remove_person(id)
			players.erase(player)
			player.queue_free()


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
	for cell: Vector2i in _tiles:
		var tile: MeshInstance3D = _tiles[cell]
		var is_open: bool = spa.grid.is_open(cell)
		var color: Color = FLOOR_COLOR if is_open else SOLID_COLOR
		Blocks.tint(tile, WET_COLOR if spa.wet.has(cell) else color)


func _draw_rooms() -> void:
	for index: int in spa.rooms.size():
		if index == _waters.size():
			_add_room(spa.rooms[index])
		var room: Room = spa.rooms[index]
		var middle: Vector2 = FloorGrid.middle(spa.gear_of(room)[1])
		# A toalha quem pede é a pessoa, com a paciência ao lado.
		if not room.wants_towel:
			_say(middle, 1.7, NEEDS[room.need(spa.balance)])
		var full: float = _level_of(room)
		_waters[index].scale.y = maxf(0.01, full)
		_waters[index].position.y = 0.4 * full + 0.1


## Quanto da sala está cheio: água na banheira, fogo na sauna.
func _level_of(room: Room) -> float:
	if room is Sauna:
		return (room as Sauna).fire / spa.balance.fire_most
	return (room as Bath).water / spa.balance.fill_seconds


## Tapume no terreno e material no corredor.
func _draw_work() -> void:
	_fence.visible = spa.work_plot >= 0
	_material.visible = spa.work_is_up
	if spa.work_plot < 0:
		return
	var cells: Array = spa.plan.plot_cells(spa.work_plot)
	var middle: Vector2 = (FloorGrid.middle(cells[0]) + FloorGrid.middle(cells[-1])) / 2.0
	var front: Vector2 = FloorGrid.middle(spa.plan.front_of(spa.work_plot))
	_fence.position = Blocks.at(middle, 0.5)
	_material.position = Blocks.at(front, 0.45)
	_say(middle, 1.3, "obra %d s" % ceili(spa.work_left))
	if not spa.work_is_up:
		_say(front, 0.3, "libere aqui para a obra", 14)


func _draw_things() -> void:
	var piled: Dictionary[int, int] = {}
	for thing: Thing in spa.things:
		if not _things.has(thing.id):
			_things[thing.id] = Blocks.box(Vector3(0.5, 0.18, 0.4), Color.WHITE)
			add_child(_things[thing.id])
		var node: MeshInstance3D = _things[thing.id]
		var is_towel: bool = thing.kind == Thing.Kind.TOWEL
		Blocks.tint(node, TOWELS[thing.state] if is_towel else TOOLS[thing.kind])
		node.visible = thing.place != Thing.Place.AWAY
		node.position = _place_of(thing, piled)


func _place_of(thing: Thing, piled: Dictionary[int, int]) -> Vector3:
	match thing.place:
		Thing.Place.HAND:
			for player: Player in players:
				if player.person.id == thing.holder:
					var ahead: Vector2 = player.person.facing * 0.5
					return player.position + Blocks.at(ahead, 1.0)
			for helper: Helper in spa.helpers:
				if helper.id == thing.holder:
					var at: Vector3 = _helpers[helper.id].position
					return at + Blocks.at(helper.facing * 0.5, 0.8)
		Thing.Place.STATION:
			var order: int = piled.get(thing.holder, 0)
			piled[thing.holder] = order + 1
			var cell: Vector2i = spa.stations[thing.holder].cells[0]
			return Blocks.at(FloorGrid.middle(cell), TABLE + 0.1 + 0.2 * order)
		Thing.Place.ROOM:
			var room: Room = spa.rooms[thing.holder]
			return Blocks.at(FloorGrid.middle(spa.gear_of(room)[2]), 1.0)
		Thing.Place.CLIENT:
			return Blocks.at(spa.client_with(thing.holder).pos, 1.5)
	return Blocks.at(thing.pos, 0.1)


func _follow_to(node: Node3D, to: Vector2, height: float) -> Vector2:
	var from: Vector2 = Vector2(node.position.x, node.position.z)
	var at: Vector2 = to if from.distance_to(to) > LEAP else from.lerp(to, _follow)
	node.position = Blocks.at(at, height)
	return at


func _draw_helpers() -> void:
	for helper: Helper in spa.helpers:
		if not _helpers.has(helper.id):
			_helpers[helper.id] = _new_body(HELPER_COLOR, 0.3, 1.1)
		var at: Vector2 = _follow_to(_helpers[helper.id], helper.pos, 0.0)
		_say(at, 1.4, TASKS[helper.task], 14)


func _draw_clients() -> void:
	for id: int in _clients.keys():
		if spa.client_with(id) == null:
			_clients[id].queue_free()
			_clients.erase(id)
	for client: Client in spa.clients:
		if not _clients.has(client.id):
			_clients[client.id] = _new_body(Color.from_hsv(client.id * 0.17, 0.25, 0.7), 0.2, 1.3)
		var node: Node3D = _clients[client.id]
		var at: Vector2 = _follow_to(node, client.pos, 0.3 if client.is_waiting() else 0.0)
		# Dentro da sala quem fala é ela, menos quando a pessoa canta.
		if client.phase != Client.Phase.BATHING or Habits.is_singing(spa, client):
			_say(at, 1.9, " ".join([HABITS[client.habit], _wish_of(client)]).strip_edges())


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


func _add_floor() -> void:
	for y: int in spa.plan.size().y:
		for x: int in spa.plan.size().x:
			var cell: Vector2i = Vector2i(x, y)
			var tile: MeshInstance3D = Blocks.box(
				Vector3(FloorGrid.CELL - 0.04, 0.1, FloorGrid.CELL - 0.04), FLOOR_COLOR
			)
			tile.position = Blocks.at(FloorGrid.middle(cell), -0.05)
			_tiles[cell] = tile
			add_child(tile)


func _add_stations() -> void:
	for station: Station in spa.stations:
		for cell: Vector2i in station.cells:
			var block: MeshInstance3D = Blocks.box(
				Vector3(1.4, TABLE, 1.4), Color(0.75, 0.75, 0.75)
			)
			block.position = Blocks.at(FloorGrid.middle(cell), TABLE / 2.0)
			add_child(block)
	for cell: Vector2i in spa.plan.cells_of("R"):
		var seat: MeshInstance3D = Blocks.box(Vector3(1.4, 0.3, 1.0), Color(0.55, 0.5, 0.62))
		seat.position = Blocks.at(FloorGrid.middle(cell), 0.15)
		add_child(seat)


func _add_room(room: Room) -> void:
	var middle: Vector2 = FloorGrid.middle(spa.gear_of(room)[1])
	var tub: MeshInstance3D = Blocks.box(Vector3(4.3, 0.5, 1.4), Color(0.85, 0.85, 0.85))
	tub.position = Blocks.at(middle, 0.25)
	add_child(tub)
	var water: MeshInstance3D = Blocks.box(
		Vector3(3.8, 0.8, 1.0), FIRE_COLOR if room is Sauna else WET_COLOR
	)
	water.position = Blocks.at(middle)
	add_child(water)
	_waters.append(water)


func _new_body(color: Color, top: float, height: float) -> Node3D:
	var node: Node3D = Node3D.new()
	var body: CylinderMesh = CylinderMesh.new()
	body.top_radius = top
	body.bottom_radius = 0.35
	body.height = height
	var trunk: MeshInstance3D = Blocks.paint(body, color)
	trunk.position.y = height / 2.0
	node.add_child(trunk)
	# Longe de tudo, para aparecer já no lugar em vez de vir da origem.
	node.position = Vector3.ONE * -100.0
	add_child(node)
	return node
