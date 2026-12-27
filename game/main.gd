class_name Main
extends Node

## Cena principal. No protótipo o spa abre direto, sem menu: o dia começa sozinho,
## Enter abre o seguinte e 1, 2 e 3 contratam.
##
## Na rede local, para testar: `-- --host --players=2` em quem hospeda e
## `-- --join=ENDEREÇO` nos outros. `--port=N` é opcional.
##
## Pela internet, com as chaves da Epic: `-- --online --players=2` cria a sala e
## mostra o código, e `-- --code=CÓDIGO` entra nela. `--relay` esconde o IP.

const NOTICES: Dictionary[Session.Reason, String] = {
	Session.Reason.HOST_LEFT: "Quem hospeda saiu.",
	Session.Reason.DROPPED: "A conexão caiu.",
	Session.Reason.CONNECT_FAILED: "Não deu para entrar na sala.",
	Session.Reason.REFUSED: "A sala está cheia ou o dia já começou.",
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
var link: Link = Link.new()
var view: PixelView = PixelView.new()
## Por que a sala acabou, para mostrar.
var notice: String = ""

var _players: int = 2
var _quitting: bool = false
## O que já está no arquivo, para gravar só quando algo muda.
var _saved: Dictionary = {}
var _notes: Notes = Notes.new(view)
var _status: Label = Label.new()


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])
	ClockGuard.install()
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
	if ROOM_OPTIONS.any(func(option: String) -> bool: return options.has(option)):
		_open_room(options)
	else:
		NetworkTime.start()
		play_alone()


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
	if arena == null or not key.pressed or key.echo:
		return
	var is_over: bool = arena.spa.phase == Spa.Phase.DONE
	if key.keycode == KEY_ENTER and is_over and multiplayer.is_server():
		_keep()
		Office.open_day(arena.spa)
	var order: int = key.keycode - KEY_1
	if order >= 0 and order < Spa.HIRABLE.size():
		arena.hire(Spa.HIRABLE[order])


func play_alone() -> void:
	_begin([1], 0)
	if not _restore():
		# Sozinho já começa com um ajudante, na lavanderia (GDD, seção 3).
		arena.spa.add_helper(Helper.Task.LAUNDRY)


## O spa guardado é sempre o de quem hospeda; o convidado recebe o estado pela rede.
func _restore() -> bool:
	_saved = SpaFile.read()
	if SpaFile.is_locked():
		notice = "Há um spa de uma versão mais nova do jogo. Este não será guardado."
	if _saved.is_empty():
		return false
	SpaFile.restore(arena.spa, _saved)
	return true


## Entre os dias tudo o que muda é gravado. Quem sai no meio volta ao começo do dia.
func _keep() -> void:
	if arena.spa.phase != Spa.Phase.DONE or not multiplayer.is_server():
		return
	var now: Dictionary = SpaFile.describe(arena.spa)
	if now == _saved:
		return
	_saved = now
	if not SpaFile.save(now) and SpaFile.path != "" and not SpaFile.is_locked():
		notice = "Não deu para guardar o spa neste computador."


## O nome da partida muda a cada vez, para a rede não confundir a nova com a velha.
@rpc("authority", "call_local", "reliable")
func _begin(crew: Array[int], number: int) -> void:
	if arena != null:
		# Não usar `queue_free`: o netfox registra por chamada adiada e acusaria nó
		# fora da árvore.
		arena.free()
	var spa: Spa = Spa.new(load("res://data/balance.tres"), load("res://data/plan.tres"))
	for id: int in crew:
		spa.add_person(id)
	spa.start_day(1)
	arena = Arena.new(spa)
	arena.name = "Arena%d" % number
	arena.notes = _notes
	view.world.add_child(arena)
	link.open(arena)
	var middle: Vector2 = Vector2(spa.plan.size()) * FloorGrid.CELL / 2.0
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
	_players = clampi(options.get("--players", "2").to_int(), 2, Session.MAX_PLAYERS)
	session.capacity = _players
	NetworkTime.after_client_sync.connect(func(_id: int) -> void: _gather())
	if room != null:
		_answer(await room.host(options.has("--relay")))
		return
	if session.host(port) != OK:
		push_error("porta %d ocupada" % port)
		get_tree().quit(1)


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
	session.locked = true
	_begin.rpc(crew, 1)
	_restore()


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
	notice = why
	session.queue_free()
	session = null
	# O netfox só notaria o fim da sala no quadro seguinte, e pararia o relógio
	# ligado aqui.
	NetworkEvents._process(0.0)
	NetworkTime.start()
	play_alone()


func _process(_delta: float) -> void:
	if arena == null:
		_status.text = "Esperando a sala encher."
		if room != null:
			_status.text = (
				"Código da sala: %s" % room.code if room.code != "" else "Falando com a Epic."
			)
		return
	_keep()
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
