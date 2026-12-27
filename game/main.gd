class_name Main
extends Node

## Cena principal. Abre no menu; as telas moram na `Interface`. Enquanto o escritório
## não tem tela, Enter abre o dia seguinte e os números contratam.
##
## Na rede local, para testar: `-- --host --players=2` em quem hospeda e
## `-- --join=ENDEREÇO` nos outros. `--port=N` é opcional. O dia abre com `--players`
## pessoas, e até a quarta ainda pode entrar depois.
##
## Pela internet, com as chaves da Epic: `-- --online --players=2` cria a sala e
## mostra o código, e `-- --code=CÓDIGO` entra nela. `--relay` esconde o IP.

const NOTICES: Dictionary[Session.Reason, String] = {
	Session.Reason.HOST_LEFT: "Quem hospeda saiu.",
	Session.Reason.DROPPED: "A conexão caiu.",
	Session.Reason.CONNECT_FAILED: "Não deu para entrar na sala.",
	Session.Reason.REFUSED: "A sala está cheia.",
}

const FAILURES: Dictionary[EosRoom.Failure, String] = {
	EosRoom.Failure.NO_ADDON: "falta a biblioteca da Epic",
	EosRoom.Failure.NO_CREDENTIALS: "faltam as chaves da Epic",
	EosRoom.Failure.NO_INTERNET: "sem internet",
	EosRoom.Failure.WRONG_CODE: "nenhuma sala com esse código",
	EosRoom.Failure.ROOM_FULL: "sala cheia",
	EosRoom.Failure.OLD_VERSION: "as versões do jogo são diferentes",
	EosRoom.Failure.SAME_PLAYER: "essa sala é deste mesmo computador",
	EosRoom.Failure.BUSY: "já existe uma sala aberta",
	EosRoom.Failure.CANCELED: "cancelado",
	EosRoom.Failure.SERVICE: "a Epic não respondeu como esperado",
}
const ROOM_OPTIONS: Array[String] = ["--host", "--join", "--online", "--code"]
## Quanto esperar a Epic apagar a sala antes de fechar assim mesmo.
const CLOSE_SECONDS: float = 3.0

var arena: Arena
## Só na sala pela internet.
var room: EosRoom
var session: Session
var ui: Interface
var link: Link = Link.new()
var view: PixelView = PixelView.new()
## Por que a sala acabou, para mostrar.
var notice: String = ""

## Com quantas pessoas a sala dos testes abre o dia.
var _players: int = 2
var _number: int = 0
var _quitting: bool = false
## O que já está no arquivo, para gravar só quando algo muda.
var _saved: Dictionary = {}
var _notes: Notes = Notes.new(view)
var _status: Label = Label.new()


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])
	ClockGuard.install()
	Options.current.load_file()
	add_child(link)
	add_child(view)
	add_child(_notes)
	add_child(_status)
	_status.position = Vector2(16, 8)
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", Color.BLACK)
	var options: Dictionary[String, String] = {}
	for argument: String in OS.get_cmdline_user_args():
		var key: String = argument.get_slice("=", 0)
		options[key] = argument.substr(key.length() + 1)
	var is_room: bool = ROOM_OPTIONS.any(func(option: String) -> bool: return options.has(option))
	if not is_room:
		_show_backdrop()
	ui = Interface.new(self, not is_room)
	add_child(ui)
	if is_room:
		_open_room(options)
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
	var finish: Callable = get_tree().quit.bind(code)
	if room == null or (room.code == "" and not room.is_busy()):
		if session != null:
			session.leave()
		finish.call()
		return
	room.closed.connect(finish, CONNECT_ONE_SHOT)
	get_tree().create_timer(CLOSE_SECONDS).timeout.connect(finish)
	room.leave()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if arena == null or PlayerInput.blocked or not key.pressed or key.echo:
		return
	var is_over: bool = arena.spa.phase == Spa.Phase.DONE
	if key.keycode == KEY_ENTER and is_over and multiplayer.is_server():
		_keep()
		Office.open_day(arena.spa)
	var order: int = key.keycode - KEY_1
	if order >= 0 and order < Spa.HIRABLE.size():
		arena.hire(Spa.HIRABLE[order])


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
	play_alone(level)


## Volta ao menu. O dia aberto não vale: o que está guardado é o começo dele.
func leave_day() -> void:
	_show_backdrop()
	ui.go(&"menu")


## Com menu por cima, sozinho, o jogo para.
func hold(on: bool) -> void:
	if arena != null:
		arena.halted = on and session == null


## O spa guardado, parado e sem ninguém, atrás do menu.
func _show_backdrop() -> void:
	var spa: Spa = _new_spa()
	var saved: Dictionary = SpaFile.read()
	if not saved.is_empty():
		SpaFile.restore(spa, saved)
	_set_arena(Arena.new(spa), "Backdrop")


## O spa guardado neste computador ou, sem nenhum, um novo no dia 1.
func _open_spa(crew: Dictionary[int, int], level: int) -> Spa:
	var spa: Spa = _new_spa()
	spa.level = level
	for id: int in crew:
		spa.add_person(id)
	_saved = SpaFile.read()
	if SpaFile.is_locked():
		notice = "Há um spa de uma versão mais nova do jogo. Este não será guardado."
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
		notice = "Não deu para guardar o spa neste computador."


## `crew` diz o primo de cada pessoa.
func _start(spa: Spa, crew: Dictionary[int, int]) -> void:
	_set_arena(Arena.new(spa, crew), "Arena%d" % _number)
	arena.notes = _notes
	ui.go(&"hud")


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
		session.leave()
		return
	_number = number
	_start(spa, crew)


## Outra pessoa entrou. Quem ainda não recebeu o começo vai saber dela por ele.
@rpc("authority", "call_remote", "reliable")
func _welcome(id: int, cousin: int) -> void:
	if arena != null:
		arena.add_player(id, cousin)


func _new_spa() -> Spa:
	return Spa.new(load("res://data/balance.tres"), load("res://data/plan.tres"))


func _set_arena(next: Arena, called: String) -> void:
	if arena != null:
		# Não usar `queue_free`: o netfox registra por chamada adiada e acusaria nó
		# fora da árvore.
		arena.free()
	arena = next
	arena.name = called
	view.world.add_child(arena)
	link.open(arena)
	var middle: Vector2 = Vector2(arena.spa.plan.size()) * FloorGrid.CELL / 2.0
	view.look_at_point(Blocks.at(middle, 0.5))


func _open_room(options: Dictionary[String, String]) -> void:
	session = Session.new()
	add_child(session)
	if options.has("--online") or options.has("--code"):
		# Antes dos sinais abaixo: a sala precisa saber do fim enquanto a sessão existe.
		room = EosRoom.new(session)
		add_child(room)
		get_tree().auto_accept_quit = false
	session.ended.connect(_on_ended)
	session.peer_left.connect(_on_left)
	if options.has("--code"):
		_answer(await room.join(options["--code"], options.has("--relay")))
		return
	var port: int = options.get("--port", str(Session.PORT)).to_int()
	if options.has("--join"):
		session.join(options["--join"], port)
		return
	_players = clampi(options.get("--players", "2").to_int(), 1, Session.MAX_PLAYERS)
	NetworkTime.after_client_sync.connect(_on_synced)
	if room != null:
		_answer(await room.host(options.has("--relay")))
	elif session.host(port) != OK:
		push_error("porta %d ocupada" % port)
		get_tree().quit(1)
	if session != null and session.is_open():
		_gather()


## O que a Epic respondeu ao criar ou entrar. Sem sala, a pessoa segue sozinha.
func _answer(failure: EosRoom.Failure) -> void:
	if failure != EosRoom.Failure.NONE and not _quitting:
		_go_alone("Sem sala: %s." % FAILURES[failure])


## Quem hospeda começa quando a sala enche e todos acertaram o relógio.
func _gather() -> void:
	var crew: Array[int] = [1]
	crew.append_array(Array(multiplayer.get_peers()).filter(NetworkTime.is_client_synced))
	if arena != null or crew.size() < _players:
		return
	var cousins: Dictionary[int, int] = {}
	for id: int in crew:
		cousins[id] = cousins.size()
	_number += 1
	_start(_open_spa(cousins, Office.MEDIUM), cousins)
	for id: int in crew.slice(1):
		_invite(id)


func _on_synced(id: int) -> void:
	if arena == null:
		_gather()
		return
	arena.add_player(id, arena.free_cousin())
	for player: Player in arena.players:
		if player.person.id == id:
			_invite(id)
		elif player.person.id != 1:
			_welcome.rpc_id(player.person.id, id, arena.players[-1].cousin)


func _on_left(id: int) -> void:
	if arena != null:
		arena.remove_player(id)


## Sem quem hospeda, cada um segue sozinho.
func _on_ended(reason: Session.Reason) -> void:
	# Fechar o jogo também encerra a sala, com a árvore já sendo desmontada.
	if reason == Session.Reason.LEFT:
		return
	_go_alone(NOTICES[reason])


func _go_alone(why: String) -> void:
	session.queue_free()
	session = null
	# O netfox só notaria o fim da sala no quadro seguinte, e pararia o relógio
	# ligado aqui.
	NetworkEvents._process(0.0)
	NetworkTime.start()
	play_alone()
	notice = why


func _process(_delta: float) -> void:
	if arena == null:
		_status.text = "Esperando a sala encher."
		if room != null:
			_status.text = (
				"Código da sala: %s" % room.code if room.code != "" else "Falando com a Epic."
			)
		return
	_keep()
	_status.visible = ui.screen_id == &"hud"
	var spa: Spa = arena.spa
	var text: String = "Dia %d   %s   R$ %d" % [spa.day, _clock(spa), spa.money]
	if spa.phase == Spa.Phase.DONE:
		text = (
			"Fim do dia %d: %d atendidos, %d irritados, R$ %d. %s abre o dia seguinte."
			% [
				spa.day,
				spa.served,
				spa.angry,
				spa.earned,
				"Enter" if multiplayer.is_server() else "Quem hospeda"
			]
		)
	_status.text = text + ("   " + notice if notice != "" else "")


func _clock(spa: Spa) -> String:
	var left: int = ceili(spa.clock)
	var text: String = "%d:%02d" % [left / 60, left % 60]
	return text if spa.phase == Spa.Phase.OPEN else "porta fechada, " + text


func _setting(key: String) -> String:
	return ProjectSettings.get_setting("application/config/" + key)
