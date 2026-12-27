extends Node

## Fotografa os estados das telas numa janela de verdade, com o jogo de verdade, e
## acusa texto ou botão fora da tela. Rodar por `tests/visual/capturas.sh`.
## `--out=PASTA --size=LxA --text=100|150 [--only=PARTE DO NOME]`.

## Até a entrada do painel terminar e as peças assentarem.
const SETTLE_SECONDS: float = 0.5
## Um por processo: os tamanhos são fotografados ao mesmo tempo.
const SAVE: String = "user://captura_%d.json"
const GUEST: int = 7
const LATE: int = 8

var _main: Main
var _failures: int = 0


## Um transporte que só diz quem joga aqui, para ver a sala como quem entrou.
class AsGuest:
	extends MultiplayerPeerExtension

	func _get_unique_id() -> int:
		return GUEST

	func _is_server() -> bool:
		return false

	func _get_connection_status() -> ConnectionStatus:
		return CONNECTION_CONNECTING

	func _poll() -> void:
		pass

	func _get_available_packet_count() -> int:
		return 0

	func _close() -> void:
		pass


## Nome do estado, o mesmo de `design/prototypes/telas.html`, e como chegar nele.
func _states() -> Dictionary[String, Callable]:
	var found: Dictionary[String, Callable] = {
		"t00-licenca": func() -> void: _main.ui.go(&"license"),
		"t01-novo": func() -> void: _main.leave_day(),
		"t01-salvo": _menu_saved,
		"t01-apagar":
		func() -> void:
			_menu_saved()
			(_main.ui.screen as MenuScreen).ask_restart(),
		"t02-sozinho": func() -> void: _main.ui.go(&"pick"),
		"t02-dificil":
		func() -> void:
			_main.ui.go(&"pick")
			var hard: Button = (_main.ui.screen as PickScreen).levels.get_child(2)
			hard.button_pressed = true
			hard.pressed.emit(),
		"t09-sozinho":
		func() -> void:
			_main.play_alone()
			PauseDialog.open(_main.ui),
		"t09-sair-sozinho":
		func() -> void:
			_main.play_alone()
			PauseDialog.ask_leave(_main.ui),
	}
	found.merge(_room_states())
	found.merge(_day_states())
	found.merge(_option_states())
	found.merge(_build_states())
	found.merge(_office_states())
	found.merge(_story_states())
	return found


func _room_states() -> Dictionary[String, Callable]:
	return {
		"t02-grupo": _group.bind(1, false),
		"t02-pronto": _group.bind(1, true),
		"t02-esperando": _group.bind(GUEST, true),
		"t02-ocupado":
		func() -> void:
			_group(GUEST, false)
			(_main.ui.screen as PickScreen)._cousin = 0
			_main.lobby.refused.emit(),
		"t03-escolher": func() -> void: _main.ui.go(&"friends"),
		"t03-digitado":
		func() -> void:
			_main.ui.go(&"friends")
			(_main.ui.screen as FriendsScreen).field.text = "K7M2Q",
		"t03-criar-espera": _form_wait.bind(false),
		"t03-entrar-espera": _form_wait.bind(true),
		"t03-erro-code": _form_error.bind(EosRoom.Failure.WRONG_CODE),
		"t03-erro-addon": _form_error.bind(EosRoom.Failure.NO_ADDON),
		"t03-erro-version": _form_error.bind(EosRoom.Failure.OLD_VERSION),
		"t03-sala": _room.bind(1, [1], &"room"),
		"t03-sala-copiado":
		func() -> void:
			_room(1, [1], &"room")
			(_main.ui.screen as RoomScreen).copy_button.text = "ROOM_COPIED",
		"t03-sala-grupo": _room.bind(1, [1, GUEST, LATE], &"room"),
		"t03-sala-queda":
		func() -> void:
			_room(1, [1, GUEST, LATE], &"room")
			_main.lobby.remove(LATE),
		"t03-sala-convidado": _room.bind(GUEST, [1, GUEST], &"room"),
		"t03-sala-no-meio": _room.bind(GUEST, [1, GUEST], &"day"),
		"t09-online": _online_pause.bind(1, false),
		"t09-sair-anfitriao": _online_pause.bind(1, true),
		"t09-sair-convidado": _online_pause.bind(GUEST, true),
		"t11-anfitriao-saiu": _ended.bind(Session.Reason.HOST_LEFT),
		"t11-conexao-caiu": _ended.bind(Session.Reason.DROPPED),
	}


func _option_states() -> Dictionary[String, Callable]:
	return {
		"t08-som": _options.bind("sound"),
		"t08-jogo": _options.bind("game"),
		"t08-teclado": _options.bind("keyboard"),
		"t08-ouvindo": func() -> void: _options("keyboard").listen(&"use"),
		"t08-conflito": _clash,
		"t08-controle": _options.bind("pad"),
		"t08-sobre": _options.bind("about"),
		"t08-licenca": func() -> void: _main.ui.go(&"read", {"file": "license_pt.txt"}),
		"t08-avisos": func() -> void: _main.ui.go(&"read", {"file": "notices.txt"}),
		"t10-abriu": _support.bind(OK),
		"t10-nao-abriu": _support.bind(ERR_CANT_OPEN),
	}


func _options(tab: String) -> OptionsScreen:
	_main.ui.go(&"options", {"tab": tab})
	return _main.ui.screen as OptionsScreen


func _clash() -> void:
	var screen: OptionsScreen = _options("keyboard")
	screen.listen(&"grab")
	var tap: InputEventKey = InputEventKey.new()
	tap.physical_keycode = KEY_SPACE
	tap.pressed = true
	screen._input(tap)


func _support(answer: Error) -> void:
	SupportScreen.opener = func(_address: String) -> Error: return answer
	_main.ui.go(&"support")


func _day_states() -> Dictionary[String, Callable]:
	return {
		"t04-normal": _day,
		"t04-dica-teclado": _tip.bind(InputDevice.Kind.KEYBOARD),
		"t04-dica-controle": _tip.bind(InputDevice.Kind.XBOX),
		"t04-impaciente":
		func() -> void:
			_day()
			_spa().clients[0].patience = 8.0,
		"t04-irritado":
		func() -> void:
			_day()
			var client: Client = _spa().clients[0]
			client.phase = Client.Phase.LEAVING
			client.pos = FloorGrid.middle(_spa().desk())
			client.habit = Client.Habit.HASTY
			client.is_angry = true,
		"t04-pagou":
		func() -> void:
			_day()
			_spa().clients[1].phase = Client.Phase.LEAVING
			_spa().clients[1].pos = FloorGrid.middle(_spa().entry_of(_spa().rooms[0]))
			_spa().rooms[0].leave(_spa().balance)
			_spa().earned += 28
			_spa().money += 28,
		"t04-ultimo-minuto":
		func() -> void:
			_day()
			_spa().clock = 48.0,
		"t04-porta-fechada":
		func() -> void:
			_day()
			_spa().clock = 37.0
			_spa().phase = Spa.Phase.CLOSING,
		"t04-transbordou":
		func() -> void:
			_day()
			_spa().clients.remove_at(1)
			var bath: Bath = _spa().rooms[0]
			bath.leave(_spa().balance)
			bath.is_used = false
			bath.tap = true
			bath.over = 5.0
			for cell: Vector2i in _spa().plan.porch_of(bath.plot):
				_spa().wet[cell] = 1.0,
		"t04-manias": _habits,
		"t04-massagem-lama": _new_rooms,
		"t04-massagem-lama-depois": _new_rooms_after,
		"loja-obra": _store_work,
		"loja-salas": _store_rooms,
		"t04-obra-sem-lugar":
		func() -> void:
			_day()
			_spa().work_is_up = false
			(_main.ui.screen as HudScreen)._stuck_for = 1.0,
		"t04-obra-pronta":
		func() -> void:
			_day()
			Bench.add_room(_spa(), Room.Kind.SAUNA, _spa().work_plot)
			_spa().work_plot = -1,
		"t04-lugar-apontado":
		func() -> void:
			_day(1)
			_main.pings._show(GUEST, FloorGrid.middle(_spa().plan.front_of(1))),
		"t04-alguem-entrou":
		func() -> void:
			_day()
			_main.arena.add_player(GUEST, 2),
		"t11-convidado-saiu":
		func() -> void:
			_day(2)
			_main.arena.remove_player(GUEST),
	}


func _build_states() -> Dictionary[String, Callable]:
	return {
		"t05-disponivel": _build.bind(1),
		"t05-sem-dinheiro":
		func() -> void:
			_build(1)
			_spa().money = 45,
		"t05-em-obra":
		func() -> void:
			_build(2)
			_spa().work_plot = 1
			_spa().money = 98,
		"t05-bloqueadas":
		func() -> void:
			_build(1)
			_spa().paid = 0
			(_main.ui.screen as BuildScreen).kind = Room.Kind.BATH,
		"t05-ocupado": _build.bind(4),
		"t05-com-cliente": _build.bind(0),
		"t05-demolir":
		func() -> void:
			_build(4)
			(_main.ui.screen as BuildScreen)._ask_demolish(),
		"t05-convidado":
		func() -> void:
			_as_guest()
			_build(1),
	}


func _story_states() -> Dictionary[String, Callable]:
	var found: Dictionary[String, Callable] = {
		"t07-sozinho": _story.bind(0, 0, 0),
		"t07-grupo": _story.bind(1, 0, 1),
		"t07-esperando": _story.bind(1, 0, 3),
	}
	for tale: int in StoryScreen.PAGES.size():
		for page: int in StoryScreen.PAGES[tale]:
			found["t07-texto-%d-%d" % [tale, page + 1]] = _story.bind(tale, page, 0)
	return found


## Com `votes`, em grupo de quatro; a partir de três, quem fotografa já aceitou.
func _story(tale: int, page: int, votes: int) -> void:
	_day()
	if votes > 0:
		_fill_room(1, [1, GUEST, LATE, LATE + 1], &"day")
		for member: GameLobby.Member in _main.lobby.members:
			member.ready = true
	_main.lobby.tell(tale)
	var voters: Array = [GUEST] if votes == 1 else [1, GUEST, LATE].slice(0, votes)
	for id: int in voters:
		_main.lobby._mark_skip(id, true, tale)
	for turn: int in page:
		(_main.ui.screen as StoryScreen).turn()


func _office_states() -> Dictionary[String, Callable]:
	return {
		"t06-resultado": _result.bind(9, 2, 212, 99),
		"t06-perfeito": _result.bind(9, 0, 268, 0),
		"t06-ruim": _result.bind(1, 8, 24, 3),
		"t06-convidado":
		func() -> void:
			_as_guest()
			_result(9, 2, 212, 99),
		"t06-planejar": _office.bind(4, 340, 1, 1),
		"t06-parcela-cedo": _office.bind(2, 340, 1, 1),
		"t06-sem-dinheiro": _office.bind(4, 35, 1, 1),
		"t06-dia-extra": _office.bind(10, 410, 4, 3),
		"t06-quitado": _office.bind(11, 1240, 5, 4),
		"t06-nao-guardou":
		func() -> void:
			_office(10, 410, 4, 3)
			_main.notice = "SAVE_LOCKED",
		"t06-planejar-convidado":
		func() -> void:
			_as_guest()
			_office(4, 340, 1, 1),
	}


func _ready() -> void:
	var args: Dictionary[String, String] = {"size": "1920x1080", "text": "100", "only": ""}
	for argument: String in OS.get_cmdline_user_args():
		args[argument.trim_prefix("--").get_slice("=", 0)] = argument.get_slice("=", 1)
	# Nunca ler nem gravar as opções e o spa de quem joga.
	Options.path = ""
	SpaFile.path = SAVE % OS.get_process_id()
	_main = load("res://game/main.tscn").instantiate()
	add_child(_main)
	Options.current.text_scale = args["text"].to_float() / 100.0
	Options.current.reduce_motion = true
	Options.current.apply()
	var parts: PackedStringArray = args["size"].split("x")
	var wanted: Vector2i = Vector2i(parts[0].to_int(), parts[1].to_int())
	# Sem borda, para o sistema não encolher a janela do tamanho da tela.
	get_window().borderless = true
	get_window().position = DisplayServer.screen_get_position()
	get_window().size = wanted
	var states: Dictionary[String, Callable] = _states()
	for id: String in states:
		if args["only"] == "" or id.contains(args["only"]):
			await _shoot(id, states[id], args["out"], wanted)
	SpaFile.erase()
	_leave_room()
	# Uma função deste arquivo presa numa variável estática derruba a Godot ao fechar.
	SupportScreen.opener = OS.shell_open
	# A thread de áudio solta o último som só depois de a cena sair.
	_main.queue_free()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	get_tree().quit(mini(_failures, 1))


func _shoot(id: String, prepare: Callable, folder: String, wanted: Vector2i) -> void:
	SpaFile.erase()
	_leave_room()
	prepare.call()
	await get_tree().create_timer(SETTLE_SECONDS).timeout
	# O macOS não desenha janela coberta por outra: esperar o quadro travaria aqui.
	RenderingServer.force_draw(false)
	var image: Image = get_window().get_texture().get_image()
	image.save_png(folder.path_join(id + ".png"))
	if image.get_size() != wanted:
		_fail(id, "imagem de %s, pedido %s" % [image.get_size(), wanted])
	_check(id, Rect2(Vector2.ZERO, wanted))


func _check(id: String, window: Rect2) -> void:
	for control: Control in _main.ui.find_children("*", "Control", true, false):
		if not (control is Label or control is Button) or not control.is_visible_in_tree():
			continue
		var box: Rect2 = (
			control.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, control.size)
		)
		if not window.grow(1.0).encloses(box):
			_fail(id, "fora da tela: %s %s" % [control.get("text"), box])
		var label: Label = control as Label
		if label == null or label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			continue
		for word: String in label.text.split(" "):
			var font: Font = label.get_theme_font(&"font")
			var wide: float = (
				font
				. get_string_size(
					word, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size(&"font_size")
				)
				. x
			)
			if wide > label.size.x + 1.0:
				_fail(id, "palavra cortada: %s" % word)


func _fail(id: String, why: String) -> void:
	_failures += 1
	printerr("FALHOU %s: %s" % [id, why])


func _menu_saved() -> void:
	var spa: Spa = Bench.spa()
	spa.day = 4
	spa.money = 340
	spa.paid = 1
	Bench.add_room(spa, Room.Kind.SAUNA, 1)
	SpaFile.save(SpaFile.describe(spa))
	_main.leave_day()


func _spa() -> Spa:
	return _main.arena.spa


func _add_client(phase: Client.Phase, pos: Vector2, patience: float) -> void:
	var client: Client = Client.new(_spa().next_client)
	_spa().next_client += 1
	client.phase = phase
	client.pos = pos
	client.wants = [Room.Kind.BATH]
	client.patience = patience
	_spa().clients.append(client)


## O dia do protótipo, parado: um cliente sentado, um à espera da toalha e uma obra.
## Com `friend`, o primo dele também joga.
func _day(friend: int = -1) -> void:
	HudScreen.learned = {&"grab": true, &"use": true}
	LastDevice.last_used = InputDevice.Kind.KEYBOARD
	_main.play_alone()
	var spa: Spa = _spa()
	spa.day = 5
	spa.money = 178
	spa.clock = 192.0
	spa.clients.clear()
	_add_client(Client.Phase.WAITING, spa._free_seat(), 47.0)
	var room: Room = spa.rooms[0]
	_add_client(Client.Phase.WANTS_TOWEL, FloorGrid.middle(spa.gear_of(room)[1]), 38.0)
	spa.clients[1].room = 0
	room.client = spa.clients[1].id
	room.wants_towel = true
	(room as Bath).water = spa.balance.fill_seconds
	(room as Bath).is_salted = true
	spa.work_kind = Room.Kind.SAUNA
	spa.work_plot = 1
	spa.work_left = 110.0
	spa.work_is_up = true
	spa.refresh_grid()
	(
		spa
		. things
		. filter(func(thing: Thing) -> bool: return thing.is_towel(Thing.State.CLEAN))[0]
		. give(Thing.Place.HAND, 1)
	)
	if friend >= 0:
		_main.arena.add_player(GUEST, friend)
	# O HUD já nasce olhando para este dia: o que mudar depois é notícia.
	_main.ui.go(&"hud")
	_main.arena.halted = true


## As seis manias na porta, um seresteiro cantando e o fogo dele no fim.
func _habits() -> void:
	_day()
	var spa: Spa = _spa()
	var sauna: Sauna = Bench.add_room(spa, Room.Kind.SAUNA, spa.work_plot)
	spa.work_plot = -1
	sauna.fire = News.EMBERS
	sauna.is_steamy = true
	_add_client(Client.Phase.BATHING, FloorGrid.middle(spa.gear_of(sauna)[1]), 30.0)
	spa.clients[-1].room = 1
	spa.clients[-1].wait = 30.0
	spa.clients[-1].habit = Client.Habit.SINGER
	sauna.client = spa.clients[-1].id
	var door: Vector2 = FloorGrid.middle(spa.plan.cells_of("D")[0])
	for habit: int in range(1, Client.Habit.size()):
		var at: Vector2 = door - Vector2(1.5 * ((habit - 1) % 3), 1.5 * floori((habit - 1) / 3.0))
		_add_client(Client.Phase.ARRIVING, at, 50.0)
		spa.clients[-1].habit = habit


## Um cliente na maca, outro de máscara, e a lama da outra sala sendo misturada.
func _new_rooms() -> void:
	_day()
	var spa: Spa = _spa()
	spa.work_plot = -1
	spa.work_is_up = false
	spa.thing_with(spa.held_by(1).id).give(Thing.Place.STATION, 2)
	var table: Massage = Bench.add_room(spa, Room.Kind.MASSAGE, 1)
	_put_in(table)
	var masked: Mud = Bench.add_room(spa, Room.Kind.MUD, 2)
	masked.has_mud = true
	masked.wants_towel = true
	_put_in(masked)
	spa.clients[-1].phase = Client.Phase.WANTS_TOWEL
	var bowl: Mud = Bench.add_room(spa, Room.Kind.MUD, 3)
	bowl.has_mud = true
	bowl.mix = 3.0
	bowl.hands = 1.0
	Bench.thing(spa, table.oil()).give(Thing.Place.HAND, 1)
	Bench.put(spa, 1, spa.entry_of(table))


func _new_rooms_after() -> void:
	_new_rooms()
	var spa: Spa = _spa()
	var oiled: Massage = spa.rooms[1]
	oiled.is_oiled = true
	oiled.hands = 1.0
	for room: Room in [
		Bench.add_room(spa, Room.Kind.MASSAGE, 4), Bench.add_room(spa, Room.Kind.MUD, 5)
	]:
		room.leave(spa.balance)
		room.is_used = true


## As duas primeiras imagens da loja: a obra com o spa aberto, e as quatro salas cheias.
func _store_work() -> void:
	_day()
	var spa: Spa = _spa()
	var sauna: Sauna = Bench.add_room(spa, Room.Kind.SAUNA, 2)
	sauna.fire = spa.balance.fire_most
	sauna.is_steamy = true
	_put_in(sauna)
	_queue([Client.Habit.HASTY, Client.Habit.SLEEPY])
	_cousins([Vector2i(5, 2), Vector2i(2, 2), Vector2i(8, 6)])


func _store_rooms() -> void:
	_new_rooms()
	var spa: Spa = _spa()
	var sauna: Sauna = Bench.add_room(spa, Room.Kind.SAUNA, 4)
	sauna.fire = spa.balance.fire_most
	sauna.is_steamy = true
	_put_in(sauna)
	_queue([Client.Habit.SINGER, Client.Habit.HASTY])
	_cousins([Vector2i(3, 6), Vector2i(7, 7), Vector2i(10, 3)])


func _queue(habits: Array[int]) -> void:
	for index: int in habits.size():
		var seat: Vector2i = _spa().plan.cells_of("R")[index * 2 + 2]
		_add_client(Client.Phase.WAITING, FloorGrid.middle(seat), 41.0)
		_spa().clients[-1].habit = habits[index]


func _cousins(cells: Array[Vector2i]) -> void:
	for index: int in cells.size():
		_main.arena.add_player(GUEST + index, index + 1)
		Bench.put(_spa(), GUEST + index, cells[index])
	# Sem os avisos de quem entrou e do que ficou pronto por cima do spa.
	_main.ui.go(&"hud")
	_main.arena.halted = true


func _put_in(room: Room) -> void:
	var spa: Spa = _spa()
	_add_client(Client.Phase.BATHING, FloorGrid.middle(spa.gear_of(room)[1]), 30.0)
	spa.clients[-1].room = spa.rooms.find(room)
	spa.clients[-1].wants = [room.kind]
	spa.clients[-1].wait = 3.0
	room.client = spa.clients[-1].id
	room.is_inside = true


## Escolher obra, com uma sauna pronta no terreno 5 e a banheira em uso.
func _build(plot: int) -> void:
	_day(1 if not multiplayer.is_server() else -1)
	_spa().work_plot = -1
	_spa().work_is_up = false
	_spa().paid = 1
	Bench.add_room(_spa(), Room.Kind.SAUNA, 4)
	_main.ui.go(&"build")
	_main.arena.halted = true
	var screen: BuildScreen = _main.ui.screen as BuildScreen
	screen.plot = plot
	screen.kind = Room.Kind.SAUNA


func _result(served: int, angry: int, earned: int, spill: int) -> void:
	_day(1 if not multiplayer.is_server() else -1)
	var spa: Spa = _spa()
	spa.day = 4
	spa.clients.clear()
	spa.served = served
	spa.angry = angry
	spa.earned = earned
	spa.worst_spill = spill
	spa.phase = Spa.Phase.DONE
	_main.ui.go(&"result")


func _office(day: int, money: int, paid: int, hired: int) -> void:
	_day(1 if not multiplayer.is_server() else -1)
	var spa: Spa = _spa()
	spa.day = day
	spa.money = money
	spa.paid = paid
	spa.helpers.clear()
	for one: Array in OfficeScreen.HELPERS.slice(0, hired):
		spa.add_helper(one[0])
	if hired == 4 or paid > 1:
		Bench.add_room(spa, Room.Kind.SAUNA, 4)
	spa.phase = Spa.Phase.DONE
	_main.ui.go(&"office")


## O dia visto por quem entrou na sala de alguém.
func _as_guest() -> void:
	NetworkEvents.enabled = false
	NetworkTime.stop()
	multiplayer.multiplayer_peer = AsGuest.new()


## Primeiro dia, ao lado das toalhas ou da banheira.
func _tip(device: InputDevice.Kind) -> void:
	HudScreen.learned.clear()
	_main.play_alone()
	var spa: Spa = _spa()
	spa.clients.clear()
	spa.money = 0
	_add_client(Client.Phase.WAITING, spa._free_seat(), 47.0)
	LastDevice.last_used = device
	var me: Person = _main.arena.mine().person
	if device == InputDevice.Kind.KEYBOARD:
		var shelf: Vector2i = spa.stations[spa.station_of(Station.Kind.SHELF)].cells[0]
		me.pos = FloorGrid.middle(shelf + Vector2i.UP)
	else:
		HudScreen.learned[&"grab"] = true
		me.pos = FloorGrid.middle(spa.plan.front_of(spa.rooms[0].plot) + Vector2i.UP)
	_main.ui.go(&"hud")
	_main.arena.halted = true


func _leave_room() -> void:
	_main._enet = "captura"
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if _main.session != null:
		_main.session.free()
		_main.session = null
	_main.lobby.clear()
	_main._show_backdrop()


## Uma sala de mentira, sem rede, vista por `me`: 1 é quem criou.
func _fill_room(me: int, ids: Array, place: StringName) -> void:
	for id: int in ids:
		_main.lobby.add(id)
		var member: GameLobby.Member = _main.lobby.find(id)
		member.ready = id != LATE
		member.chosen = true
	_main.lobby.place = place
	# Aberta à parte: a sessão de verdade ligaria o transporte.
	_main.session = Session.new()
	if me != 1:
		multiplayer.multiplayer_peer = AsGuest.new()


func _room(me: int, ids: Array, place: StringName) -> void:
	_fill_room(me, ids, place)
	_main._show_backdrop()
	_main.ui.go(&"room")


func _group(me: int, everyone: bool) -> void:
	_fill_room(me, [1, GUEST, LATE], &"pick")
	_main.lobby.find(LATE).ready = true
	_main.lobby.find(LATE).chosen = everyone
	_main.ui.go(&"pick")


func _form_wait(joining: bool) -> void:
	_main.ui.go(&"friends")
	(_main.ui.screen as FriendsScreen)._wait(joining)


func _form_error(failure: EosRoom.Failure) -> void:
	_form_wait(true)
	(_main.ui.screen as FriendsScreen)._code = "K7M2Q"
	_main.ui.room_ended(failure, Session.Reason.CONNECT_FAILED)


func _online_pause(me: int, leaving: bool) -> void:
	_main.play_alone()
	if me != 1:
		# O relógio mandaria estado por um transporte que não existe. O netfox o religaria.
		NetworkEvents.enabled = false
		NetworkTime.stop()
	_fill_room(me, [1, GUEST], &"day")
	if leaving:
		PauseDialog.ask_leave(_main.ui)
	else:
		PauseDialog.open(_main.ui)


func _ended(reason: Session.Reason) -> void:
	_menu_saved()
	_main.ui.room_ended(EosRoom.Failure.NONE, reason)
