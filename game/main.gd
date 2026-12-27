class_name Main
extends Node

## Cena principal: junta o spa, a sala e a interface. Abre no menu.
##
## Com argumentos, só para testes, a sala abre direto e o dia começa quando ela tem
## `--players` pessoas; até a quarta ainda pode entrar depois. Na rede local:
## `-- --host --players=2` em quem hospeda e `-- --join=ENDEREÇO` nos outros, com
## `--port=N` opcional. Pela internet, com as chaves da Epic: `-- --online --players=2`
## cria a sala, e `-- --code=CÓDIGO` entra nela. `--relay` esconde o IP.
##
## `-- --enet[=ENDEREÇO] --port=N` mantém o menu e abre a sala dele na rede local, com
## o código `ENET_CODE`, para testar as telas sem as chaves da Epic.

const ROOM_OPTIONS: Array[String] = ["--host", "--join", "--online", "--code"]
## Quanto esperar a Epic apagar a sala antes de fechar assim mesmo.
const CLOSE_SECONDS: float = 3.0
const HUSH_SECONDS: float = 0.15
## Código da sala do menu quando ela é na rede local.
const ENET_CODE: String = "TESTE"

## O spa em jogo ou, sem ninguém, o que fica parado atrás do menu.
var arena: Arena
## Só na sala pela internet.
var room: EosRoom
var session: Session
var lobby: GameLobby = GameLobby.new()
var ui: Interface
var link: Link = Link.new()
var view: PixelView = PixelView.new()
var pings: Pings = Pings.new(self)
var music: Music = Music.new(self)
## Chave do aviso sobre a gravação, ou vazio.
var notice: String = ""
## Quem hospeda já passou do resultado do dia para o escritório.
var office_open: bool = false

## Com quantas pessoas a sala dos testes abre o dia sozinha. Zero espera o botão.
var _players: int = 0
## Endereço da sala na rede local, ou vazio para usar a Epic.
var _enet: String = ""
var _port: int = Session.PORT
var _relay: bool = false
## Muda a cada `leave_room`, para as esperas da sala anterior desistirem.
var _attempt: int = 0
## Sala da Epic que já não é nossa e ainda espera a resposta dela.
var _closing: EosRoom
## Última tela de quem hospeda que o convidado acompanhou.
var _followed: StringName = &""
var _number: int = 0
var _quitting: bool = false
## O que já está no arquivo, para gravar só quando algo muda.
var _saved: Dictionary = {}


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])
	ClockGuard.install()
	Options.current.load_file()
	add_child(link)
	add_child(lobby)
	lobby.changed.connect(_follow)
	add_child(view)
	add_child(pings)
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var key: String = argument.get_slice("=", 0)
		options[key] = argument.substr(key.length() + 1)
	var is_room: bool = ROOM_OPTIONS.any(func(option: String) -> bool: return options.has(option))
	_port = options.get("--port", str(Session.PORT)).to_int()
	_relay = options.has("--relay")
	if options.has("--enet"):
		_enet = options["--enet"] if options["--enet"] != "" else "127.0.0.1"
	_show_backdrop()
	add_child(music)
	ui = Interface.new(self, not is_room)
	add_child(ui)
	if is_room:
		_open_by_options(options)
	else:
		NetworkTime.start()


func _exit_tree() -> void:
	NetworkTime.stop()


func _notification(what: int) -> void:
	# Até abrir uma sala da Epic, a Godot fecha sozinha.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not get_tree().auto_accept_quit:
		quit()


## Fecha o jogo. Sair direto deixaria na Epic uma sala sem ninguém, que o código
## ainda acha: o login sai da árvore antes de a sala conseguir se apagar.
func quit(code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	var finish: Callable = _finish_quit.bind(code)
	var last: EosRoom = room
	if last == null and is_instance_valid(_closing):
		last = _closing
	if last == null or (last == room and room.code == "" and not room.is_busy()):
		if session != null:
			session.leave()
		finish.call()
		return
	last.closed.connect(finish, CONNECT_ONE_SHOT)
	get_tree().create_timer(CLOSE_SECONDS).timeout.connect(finish)
	if last == room:
		room.leave()


func _finish_quit(code: int) -> void:
	# A thread de áudio leva um instante para soltar o que tocava; sair antes deixa
	# recurso preso, e a Godot acusa erro.
	process_mode = Node.PROCESS_MODE_DISABLED
	for player: AudioStreamPlayer in find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	await get_tree().create_timer(HUSH_SECONDS).timeout
	get_tree().quit(code)


## Abre o spa guardado ou, sem nenhum, um novo na dificuldade pedida.
func play_alone(level: int = Office.MEDIUM) -> void:
	notice = ""
	_number += 1
	var crew: Dictionary[int, int] = {1: Options.current.cousin}
	var spa: Spa = _open_spa(crew, level)
	if _saved.is_empty():
		# Sozinho já começa com um ajudante, na lavanderia (GDD, seção 3).
		spa.add_helper(Helper.Task.LAUNDRY)
	_start(spa, crew)


## Outro spa, no lugar do que estiver guardado.
func start_over(cousin: int, level: int) -> void:
	Options.current.cousin = cousin
	Options.current.save()
	SpaFile.erase()
	lobby.tell(0)
	play_alone(level)


## Volta ao menu, saindo da sala. Para quem hospeda, o dia aberto não vale: o que está
## guardado é o começo dele.
func leave_day() -> void:
	leave_room()
	_show_backdrop()
	ui.go(&"menu")


## Com menu por cima, sozinho, o jogo para. O spa atrás do menu está sempre parado, e o
## da cena da história também, mesmo em grupo.
func hold(on: bool) -> void:
	arena.halted = arena.players.is_empty() or (on and session == null) or lobby.tale >= 0


## Abre a sala. O código aparece na tela dela.
func create_room() -> void:
	if not await _new_session():
		return
	var attempt: int = _attempt
	session.peer_joined.connect(lobby.add)
	NetworkTime.after_client_sync.connect(_on_synced)
	var failure: EosRoom.Failure = EosRoom.Failure.NONE
	if _enet == "":
		failure = await _ask_epic("")
	else:
		session.ended.connect(_on_ended)
		if session.host(_port) != OK:
			failure = EosRoom.Failure.SERVICE
	if attempt != _attempt:
		return
	if failure != EosRoom.Failure.NONE:
		_give_up_room(failure)
		return
	lobby.open(Options.current.cousin, SpaFile.read().get("level", Office.MEDIUM))
	open_place(&"room")
	_gather()


## Entra numa sala. A tela muda quando chega a lista de quem está nela.
func join_room(code: String) -> void:
	if not await _new_session():
		return
	var attempt: int = _attempt
	var failure: EosRoom.Failure = EosRoom.Failure.NONE
	if _enet == "":
		failure = await _ask_epic(code)
	else:
		session.ended.connect(_on_ended)
		if EosRoom.normalize_code(code) != ENET_CODE:
			failure = EosRoom.Failure.WRONG_CODE
		elif session.join(_enet, _port) != OK:
			failure = EosRoom.Failure.SERVICE
	if attempt == _attempt and failure != EosRoom.Failure.NONE:
		_give_up_room(failure)


## Vazio em quem hospeda, com a sala aberta: a Epic a desfez e ninguém mais entra.
func room_code() -> String:
	if room != null:
		return room.code
	return ENET_CODE if _enet != "" else ""


## Sai da sala, ou desiste de entrar. Para quem hospeda, ela acaba para todos.
func leave_room() -> void:
	_attempt += 1
	lobby.tale = -1
	if session == null:
		return
	# Quem sai não vê os outros partirem, e o próximo a hospedar também será o 1.
	NetworkIdentityServer.erase_peer(1)
	for peer: int in multiplayer.get_peers():
		NetworkIdentityServer.erase_peer(peer)
	if NetworkTime.after_client_sync.is_connected(_on_synced):
		NetworkTime.after_client_sync.disconnect(_on_synced)
	# Antes de tudo: sair pela `EosRoom` também encerra a sessão.
	if session.ended.is_connected(_on_ended):
		session.ended.disconnect(_on_ended)
	if room != null:
		room.leave()
		# Com um pedido no ar, quem aposenta o nó é quem espera a resposta.
		_closing = room
		if not room.is_busy():
			_retire(room)
		room = null
	session.leave()
	# Fora da árvore já, para o nome `Session` ficar livre.
	remove_child(session)
	session.queue_free()
	session = null
	link.close()
	_followed = &""
	lobby.clear()
	if not arena.players.is_empty():
		_show_backdrop()
	_restart_clock()


## Muda a tela de quem hospeda e leva os convidados junto.
func open_place(place: StringName) -> void:
	lobby.go_to(place)
	ui.go(place)


## Ninguém que já pode entrar está escolhendo o primo.
func can_open() -> bool:
	return multiplayer.is_server() and lobby.undecided() == null


## Abre o spa de quem hospeda com quem está pronto. Os outros entram ao ficar prontos.
func open_spa() -> void:
	if not can_open():
		return
	var crew: Dictionary[int, int] = lobby.crew()
	_number += 1
	var spa: Spa = _open_spa(crew, lobby.level)
	# A sala aberta por argumento é dos testes, que não esperam pela história.
	if _saved.is_empty() and _players == 0:
		lobby.tell(0)
	lobby.go_to(&"day")
	Office.set_level(spa, lobby.level)
	_start(spa, crew)
	for id: int in crew:
		if id != 1:
			_invite(id)


## O spa guardado, parado e sem ninguém, atrás do menu.
func _show_backdrop() -> void:
	var spa: Spa = _new_spa()
	var saved: Dictionary = SpaFile.read()
	if not saved.is_empty():
		SpaFile.restore(spa, saved)
	link.close()
	_set_arena(Arena.new(spa), "Backdrop")
	arena.halted = true


## O spa guardado neste computador ou, sem nenhum, um novo no dia 1.
func _open_spa(crew: Dictionary[int, int], level: int) -> Spa:
	var spa: Spa = _new_spa()
	spa.level = level
	for id: int in crew:
		spa.add_person(id)
	_saved = SpaFile.read()
	if SpaFile.is_locked():
		notice = "SAVE_LOCKED"
	if _saved.is_empty():
		spa.start_day(1)
	else:
		SpaFile.restore(spa, _saved)
	return spa


## Entre os dias tudo o que muda é gravado. Quem sai no meio volta ao começo do dia.
func _keep() -> void:
	if arena.players.is_empty() or arena.spa.phase != Spa.Phase.DONE or not multiplayer.is_server():
		return
	var now: Dictionary = SpaFile.describe(arena.spa)
	if now == _saved:
		return
	_saved = now
	if not SpaFile.save(now) and SpaFile.path != "" and not SpaFile.is_locked():
		notice = "SAVE_FAILED"


## Do resultado para o escritório, com todo mundo.
func open_office() -> void:
	_show_office.rpc()


## A tela do resultado olha para isto: o aviso pode chegar antes do fim do dia.
@rpc("authority", "call_local", "reliable")
func _show_office() -> void:
	office_open = true


## Paga a parcela da vez e conta o que veio com ela.
func pay() -> void:
	if multiplayer.is_server() and Office.pay(arena.spa):
		_keep()
		lobby.tell(arena.spa.paid)


func open_day() -> void:
	_keep()
	Office.open_day(arena.spa)


## `crew` diz o primo de cada pessoa.
func _start(spa: Spa, crew: Dictionary[int, int]) -> void:
	_set_arena(Arena.new(spa, crew), "Arena%d" % _number)
	link.open(arena)
	office_open = false
	_show_place()


## A tela de quem está no spa: a cena aberta ou, sem ela, o escritório ou o dia.
func _show_place() -> void:
	if lobby.tale >= 0:
		ui.go(&"story")
	else:
		ui.go(&"office" if arena.spa.phase == Spa.Phase.DONE else &"hud")


## O spa vai primeiro, por `Link.send_first`: quem chega no meio do dia já entra nele.
func _invite(id: int) -> void:
	var crew: Dictionary[int, int] = {}
	for player: Player in arena.players:
		crew[player.person.id] = player.cousin
	link.send_first(id, arena.spa)
	_begin.rpc_id(id, crew, _number)


## O número muda a cada partida, para a rede não confundir a nova com a velha.
@rpc("authority", "call_remote", "reliable")
func _begin(crew: Dictionary[int, int], number: int) -> void:
	var spa: Spa = _new_spa()
	if not link.take_first(spa):
		push_error("o estado do spa não chegou inteiro")
		session.host_gone()
		return
	_number = number
	_start(spa, crew)


## Outra pessoa entrou. Quem ainda não recebeu o começo vai saber dela por ele.
@rpc("authority", "call_remote", "reliable")
func _welcome(id: int, cousin: int) -> void:
	if not arena.players.is_empty():
		arena.add_player(id, cousin)


func _new_spa() -> Spa:
	return Spa.new(load("res://data/balance.tres"), load("res://data/plan.tres"))


func _set_arena(next: Arena, called: String) -> void:
	pings.clear()
	if arena != null:
		# Não usar `queue_free`: o netfox registra por chamada adiada e acusaria nó
		# fora da árvore.
		arena.free()
	arena = next
	arena.name = called
	view.world.add_child(arena)
	var middle: Vector2 = Vector2(arena.spa.plan.size()) * FloorGrid.CELL / 2.0
	view.look_at_point(Blocks.at(middle, 0.5))


func _open_by_options(options: Dictionary[String, String]) -> void:
	if options.has("--host") or options.has("--join"):
		_enet = options.get("--join", "127.0.0.1")
	if options.has("--join") or options.has("--code"):
		join_room(options.get("--code", ENET_CODE))
		return
	_players = clampi(options.get("--players", "2").to_int(), 1, Session.MAX_PLAYERS)
	create_room()


## Na sala aberta por argumento, o dia começa quando há gente bastante, sem escolha.
func _gather() -> void:
	if _players > 0 and lobby.place != &"day" and lobby.crew().size() >= _players:
		for member: GameLobby.Member in lobby.members:
			member.chosen = true
		open_spa()


## Falso se outro pedido, ou a desistência, passou na frente durante a espera.
func _new_session() -> bool:
	leave_room()
	var attempt: int = _attempt
	# Na sala, o netfox liga o relógio sozinho.
	NetworkTime.stop()
	# O laço do relógio anterior só morre quando acorda. Se achasse a sala nova aberta,
	# mediria a hora de quem hospeda antes de recebê-la.
	await get_tree().create_timer(NetworkTimeSynchronizer.sync_interval).timeout
	# Dois pedidos de login ao mesmo tempo atrapalham a Epic.
	while attempt == _attempt and is_instance_valid(_closing) and _closing.is_busy():
		await get_tree().process_frame
	if attempt != _attempt:
		return false
	session = Session.new()
	add_child(session)
	session.peer_left.connect(_on_left)
	return true


## Cria a sala, sem código, ou procura a do código.
func _ask_epic(code: String) -> EosRoom.Failure:
	var opening: EosRoom = EosRoom.new(session)
	# Depois da `EosRoom`: ela precisa saber do fim enquanto a sessão existe.
	session.ended.connect(_on_ended)
	var attempt: int = _attempt
	room = opening
	add_child(opening)
	get_tree().auto_accept_quit = false
	# Quem caiu ainda ocupa lugar na Epic por um tempo; com folga, volta logo. O teto
	# de verdade é o da `Session`.
	opening.max_players = Session.MAX_PLAYERS + Session.SPARE_SLOTS
	var failure: EosRoom.Failure
	if code == "":
		failure = await opening.host(_relay)
	else:
		failure = await opening.join(code, _relay)
	if attempt != _attempt:
		_retire(opening)
	return failure


## A Epic pode ainda estar apagando a sala: liberado agora, o nó não ouviria a resposta.
func _retire(old: EosRoom) -> void:
	if is_inside_tree():
		get_tree().create_timer(CLOSE_SECONDS).timeout.connect(old.queue_free)


func _give_up_room(failure: EosRoom.Failure) -> void:
	leave_room()
	ui.room_ended(failure, Session.Reason.CONNECT_FAILED)


func _restart_clock() -> void:
	NetworkTime.stop()
	# Quem sai antes de acertar o relógio deixa o `NetworkTime.start` esperando, e ele
	# acordaria junto com o da próxima sala.
	for pending: Dictionary in NetworkTimeSynchronizer.on_initial_sync.get_connections():
		NetworkTimeSynchronizer.on_initial_sync.disconnect(pending["callable"])
	# O netfox só notaria o fim da sala no quadro seguinte, e pararia o relógio ligado
	# aqui.
	NetworkEvents._process(0.0)
	NetworkTime.start()


## O convidado vai para onde quem hospeda estiver. Quem chega com o spa aberto espera na
## sala até acertar o relógio, e `_begin` o leva para dentro.
func _follow() -> void:
	if not arena.players.is_empty() and (lobby.tale >= 0) != (ui.screen_id == &"story"):
		_show_place()
	var me: GameLobby.Member = lobby.me()
	if me == null or multiplayer.is_server():
		return
	var to: StringName = lobby.place
	if to == &"day":
		if me.ready:
			return
		to = &"room"
	if to == _followed or not to in [&"room", &"pick"]:
		return
	_followed = to
	ui.go(to)


func _on_synced(id: int) -> void:
	lobby.mark_ready(id)
	var member: GameLobby.Member = lobby.find(id)
	if member == null:
		return
	if lobby.place != &"day":
		_gather()
		return
	arena.add_player(id, member.cousin)
	for player: Player in arena.players:
		if player.person.id == id:
			_invite(id)
		elif player.person.id != 1:
			_welcome.rpc_id(player.person.id, id, member.cousin)


func _on_left(id: int) -> void:
	if multiplayer.is_server():
		lobby.remove(id)
	arena.remove_player(id)


## Sem quem hospeda, a sala acaba e todos voltam ao menu.
func _on_ended(reason: Session.Reason) -> void:
	# Fechar o jogo também encerra a sala, com a árvore já sendo desmontada.
	if reason == Session.Reason.LEFT:
		return
	leave_room()
	ui.room_ended(EosRoom.Failure.NONE, reason)


func _process(_delta: float) -> void:
	_keep()


func _setting(key: String) -> String:
	return ProjectSettings.get_setting("application/config/" + key)
