class_name HudSigns
extends Control

## Os balões da T04 por cima do spa: o que cada sala e cada cliente pede, a obra, os
## lugares apontados e o que os botões fazem agora. Só lê o estado.

const SERVICES: PackedStringArray = ["banheira", "sauna", "massagem", "lama"]
## Figura e texto do passo que falta. O que não está aqui não pede nada.
const STEPS: Dictionary[int, Array] = {
	Room.Need.OPEN_TAP: ["torneira", "STEP_OPEN_TAP"],
	Room.Need.FILLING: ["torneira", "STEP_FILLING"],
	Room.Need.CLOSE_TAP: ["torneira", "STEP_CLOSE_TAP"],
	Room.Need.SALTS: ["sais", "STEP_SALTS"],
	Room.Need.READY: ["ok", "STEP_READY"],
	Room.Need.EMPTY: ["banheira", "STEP_EMPTY"],
	Room.Need.DRAINING: ["banheira", "STEP_DRAINING"],
	Room.Need.ADD_WOOD: ["lenha", "STEP_WOOD"],
	Room.Need.STEAM: ["balde", "STEP_STEAM"],
	Room.Need.SWEEP: ["sauna", "STEP_SWEEP"],
	Room.Need.HEAT: ["balde", "STEP_HEAT"],
	Room.Need.WAKE: ["relogio", "STEP_WAKE"],
	Room.Need.ROSEMARY: ["alecrim", "STEP_ROSEMARY"],
	Room.Need.LAVENDER: ["lavanda", "STEP_LAVENDER"],
	Room.Need.RUB: ["maos", "STEP_RUB"],
	Room.Need.SHEET: ["lencol", "STEP_SHEET"],
	Room.Need.MUD: ["lama", "STEP_MUD"],
	Room.Need.MIX: ["lama", "STEP_MIX"],
	Room.Need.SPREAD: ["maos", "STEP_SPREAD"],
	Room.Need.RINSE: ["balde", "STEP_RINSE"],
	Room.Need.BASIN: ["lama", "STEP_BASIN"],
}
## Nome da mania, na ordem de `Client.Habit`. Aparece da porta até a pessoa se sentar.
const HABITS: PackedStringArray = [
	"",
	"HABIT_SINGER",
	"HABIT_HASTY",
	"HABIT_CHILLY",
	"HABIT_FICKLE",
	"HABIT_THRIFTY",
	"HABIT_SLEEPY"
]
## O que Usar faz em cada passo, sem nada na mão que mude isso.
const USES: Dictionary[int, String] = {
	Room.Need.OPEN_TAP: "ACT_OPEN_TAP",
	Room.Need.FILLING: "ACT_CLOSE_TAP",
	Room.Need.CLOSE_TAP: "ACT_CLOSE_TAP",
	Room.Need.SALTS: "STEP_SALTS",
	Room.Need.EMPTY: "ACT_EMPTY",
	Room.Need.ADD_WOOD: "STEP_WOOD",
	Room.Need.STEAM: "STEP_STEAM",
	Room.Need.HEAT: "STEP_STEAM",
	Room.Need.WAKE: "ACT_WAKE",
	Room.Need.ROSEMARY: "STEP_ROSEMARY",
	Room.Need.LAVENDER: "STEP_LAVENDER",
	Room.Need.MUD: "STEP_MUD",
	Room.Need.RINSE: "STEP_RINSE",
}
## O que segurar Usar faz em cada passo.
const LABORS: Dictionary[int, String] = {
	Room.Need.SWEEP: "ACT_SWEEP",
	Room.Need.RUB: "ACT_RUB",
	Room.Need.SHEET: "ACT_SHEET",
	Room.Need.MIX: "ACT_MIX",
	Room.Need.SPREAD: "ACT_SPREAD",
	Room.Need.BASIN: "ACT_BASIN",
}
## Largar em cada posto, na ordem de `Station.Kind`.
const STORES: PackedStringArray = [
	"ACT_WASH", "ACT_DRY", "ACT_SHELF", "ACT_COUNTER", "ACT_WOODPILE", "ACT_WELL", "ACT_CLAY"
]
## Toalha na ordem de `Thing.State`; o resto, na de `Thing.Kind`.
const TOWELS: PackedStringArray = ["_TOWEL", "_TOWEL_USED", "_TOWEL_WET"]
const TOOLS: PackedStringArray = [
	"", "_SALTS", "_MOP", "_WOOD", "_BUCKET", "_ROSEMARY", "_LAVENDER", "_MUD"
]
## Alturas, em metros.
const OVER_HEAD: float = 1.7
const OVER_SEAT: float = 1.45
const OVER_PLACE: float = 0.3
## Do meio da entrada da sala para a frente dela.
const PORCH: Vector2 = Vector2(0, 0.3)
const GAP: float = 6.0
const EDGE: float = 8.0

var view: PixelView
## Balões à vista: `room:0`, `client:3`, `work`, `ping:1`.
var balloons: Dictionary[String, Balloon] = {}
var act: PanelContainer = PanelContainer.new()
## Texto de cada botão, em `Spa.Verb`: pegar e usar.
var acts: Array[UiLabel] = []

var _rows: Array[HBoxContainer] = []
## Lugar de cada balão deste quadro, na ordem em que ganham espaço.
var _spots: Dictionary[Control, Vector2] = {}


func _init(in_view: PixelView) -> void:
	view = in_view
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	act.theme_type_variation = &"Sign"
	var lines: VBoxContainer = UiKit.column(&"TightColumn")
	act.add_child(lines)
	for action: StringName in [&"grab", &"use"]:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		lines.add_child(row)
		row.add_child(Prompt.new(action, Balloon.ICON))
		acts.append(UiKit.one_line(""))
		row.add_child(acts[-1])
		_rows.append(row)
	add_child(act)


## Redesenha tudo para o estado de agora.
func follow(arena: Arena, spots: Dictionary[int, Vector2]) -> void:
	_spots.clear()
	var is_open: bool = arena.spa.phase != Spa.Phase.DONE
	if is_open:
		for index: int in arena.spa.rooms.size():
			_show_room(arena.spa, index)
		_show_work(arena.spa)
		for client: Client in arena.spa.clients:
			_show_client(arena.spa, client)
	for id: int in spots:
		var player: Player = arena.player_with(id)
		if player != null:
			_balloon("ping:%d" % id, spots[id], OVER_PLACE).tell(
				Player.COUSINS[player.cousin], "HUD_HERE"
			)
	_show_act(arena.spa, arena.mine() if is_open else null)
	for id: String in balloons.keys():
		if not _spots.has(balloons[id]):
			balloons[id].queue_free()
			balloons.erase(id)
	_place()


func _show_room(spa: Spa, index: int) -> void:
	var room: Room = spa.rooms[index]
	var need: Room.Need = room.need(spa.balance)
	var at: Vector2 = FloorGrid.middle(spa.entry_of(room)) + PORCH
	var client: Client = spa.client_with(room.client)
	if need == Room.Need.TOWEL and client != null:
		_balloon("room:%d" % index, at, 0.0).tell_wait("toalha", ceili(client.patience))
	elif STEPS.has(need):
		var step: Array = STEPS[need]
		var balloon: Balloon = _balloon("room:%d" % index, at, 0.0)
		if client != null and News.is_hurt(spa, client):
			balloon.tell_wait(step[0], ceili(client.patience), step[1])
		else:
			balloon.tell(step[0], step[1], "", need == Room.Need.CLOSE_TAP)
	elif News.is_fire_low(spa, room):
		_balloon("room:%d" % index, at, 0.0).tell("lenha", "STEP_WOOD", "", true)


func _show_work(spa: Spa) -> void:
	if spa.work_plot < 0:
		return
	var cells: Array = spa.plan.plot_cells(spa.work_plot)
	var middle: Vector2 = (FloorGrid.middle(cells[0]) + FloorGrid.middle(cells[-1])) / 2.0
	var balloon: Balloon = _balloon("work", middle, OVER_PLACE)
	if spa.work_is_up:
		balloon.tell("martelo", "", clock(spa.work_left))
	else:
		balloon.tell("martelo", "", TranslationServer.translate("SIGN_STOPPED"), true)


func _show_client(spa: Spa, client: Client) -> void:
	var id: String = "client:%d" % client.id
	match client.phase:
		Client.Phase.ARRIVING, Client.Phase.WAITING:
			var is_seated: bool = client.phase == Client.Phase.WAITING
			var height: float = OVER_SEAT if is_seated else OVER_HEAD
			var balloon: Balloon = _balloon(id, client.pos, height)
			var service: String = SERVICES[client.wants[0]]
			var habit: String = "" if is_seated else HABITS[client.habit]
			if Habits.is_in_doubt(client):
				balloon.tell(service, habit, "?")
			else:
				balloon.tell_wait(service, ceili(client.patience), habit)
		Client.Phase.BATHING:
			if Habits.is_singing(spa, client):
				_balloon(id, client.pos, OVER_SEAT).tell("feliz", "SIGN_SINGING")
		Client.Phase.LEAVING:
			# Ainda dá para pegar a toalha de volta.
			if spa.first_in(Thing.Place.CLIENT, client.id) != null:
				_balloon(id, client.pos, OVER_HEAD).tell("toalha_usada", "SIGN_TAKING", "", true)


func _show_act(spa: Spa, me: Player) -> void:
	act.visible = false
	if me == null:
		return
	for verb: int in [Spa.Verb.GRAB, Spa.Verb.USE]:
		var words: Array = words_for(spa, me.person, verb)
		_rows[verb].visible = not words.is_empty()
		if not words.is_empty():
			act.visible = true
			if acts[verb].key != words[0] or acts[verb].args != words[1]:
				acts[verb].show_text(words[0], words[1])
	if act.visible:
		_spots[act] = _on_canvas(Blocks.at(me.person.pos, OVER_HEAD))


## O que este botão faria agora: [chave, argumentos], ou vazio.
static func words_for(spa: Spa, person: Person, verb: Spa.Verb) -> Array:
	var target: Vector2i = Reach.target_of(spa, person, verb)
	if verb == Spa.Verb.USE:
		var use: String = _use_key(spa, person, target)
		return [] if use == "" else [use, []]
	var held: Thing = spa.held_by(person.id)
	var taken: Thing = null
	match target.x:
		Spa.Target.NONE, Spa.Target.FLOOR:
			return []
		Spa.Target.THING:
			taken = spa.thing_with(target.y)
		Spa.Target.PERSON:
			return ["ACT_HAND", []]
		Spa.Target.CLIENT:
			return ["ACT_TAKE_BACK", []]
		Spa.Target.STATION:
			if held != null:
				return [STORES[spa.stations[target.y].kind], []]
			taken = spa.ready_at(target.y)
		Spa.Target.ROOM:
			if held != null:
				return ["ACT_DELIVER", []]
			taken = spa.first_in(Thing.Place.ROOM, target.y)
	return ["ACT_GRAB", [TranslationServer.translate("ITEM" + name_of(taken))]]


static func _use_key(spa: Spa, person: Person, target: Vector2i) -> String:
	var held: Thing = spa.held_by(person.id)
	if target.x == Spa.Target.ROOM:
		var need: Room.Need = spa.rooms[target.y].need(spa.balance)
		if held != null and held.kind == Thing.Kind.SALTS and need == Room.Need.CLOSE_TAP:
			# Cheia, os sais entram mesmo com a torneira aberta.
			return "STEP_SALTS" if not (spa.rooms[target.y] as Bath).is_salted else USES[need]
		if held != null and held.kind == Thing.Kind.WOOD and need != Room.Need.WAKE:
			return "STEP_WOOD" if spa.rooms[target.y] is Sauna else USES.get(need, "")
		return USES.get(need, "")
	if Reach.puddle_of(spa, person).x >= 0:
		return "ACT_MOP"
	var labor: int = Reach.labor_of(spa, person)
	return "" if labor < 0 else LABORS[spa.rooms[labor].need(spa.balance)]


## Fim da chave de texto de um objeto.
static func name_of(thing: Thing) -> String:
	return TOWELS[thing.state] if thing.kind == Thing.Kind.TOWEL else TOOLS[thing.kind]


static func clock(seconds: float) -> String:
	var left: int = ceili(seconds)
	return "%d:%02d" % [left / 60, left % 60]


func _balloon(id: String, at: Vector2, height: float) -> Balloon:
	if not balloons.has(id):
		balloons[id] = Balloon.new()
		add_child(balloons[id])
		move_child(act, -1)
		for part: Node in balloons[id].find_children("*", "Control", true, false):
			(part as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		balloons[id].mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spots[balloons[id]] = _on_canvas(Blocks.at(at, height))
	return balloons[id]


func _on_canvas(at: Vector3) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * view.on_screen(at)


## Centrados em cima do ponto. Quem chega depois sobe até não cobrir os outros.
func _place() -> void:
	var taken: Array[Rect2] = []
	for box: Control in _spots:
		var wanted: Vector2 = box.get_combined_minimum_size()
		var at: Rect2 = Rect2(_spots[box] - Vector2(wanted.x / 2.0, wanted.y), wanted)
		at.position.x = clampf(at.position.x, EDGE, maxf(EDGE, size.x - wanted.x - EDGE))
		var is_free: bool = false
		while not is_free:
			is_free = true
			for other: Rect2 in taken:
				if at.intersects(other):
					at.position.y = other.position.y - wanted.y - GAP
					is_free = false
		at.position.y = maxf(EDGE, at.position.y)
		taken.append(at)
		box.position = at.position
		box.size = wanted
