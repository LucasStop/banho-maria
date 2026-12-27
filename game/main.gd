class_name Main
extends Node

## Cena principal. No protótipo o spa abre direto, sem menu: o dia começa sozinho,
## Enter abre o seguinte e 1, 2 e 3 contratam.
##
## Na rede local, para testar: `-- --host --players=2` em quem hospeda e
## `-- --join=ENDEREÇO` nos outros. `--port=N` é opcional.

const NOTICES: Dictionary[Session.Reason, String] = {
	Session.Reason.HOST_LEFT: "Quem hospeda saiu.",
	Session.Reason.DROPPED: "A conexão caiu.",
	Session.Reason.CONNECT_FAILED: "Não deu para entrar na sala.",
	Session.Reason.REFUSED: "A sala está cheia ou o dia já começou.",
}

var arena: Arena
var session: Session
var link: Link = Link.new()
var view: PixelView = PixelView.new()
## Por que a sala acabou, para mostrar.
var notice: String = ""

var _players: int = 2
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
	if options.has("--host") or options.has("--join"):
		_open_room(options)
	else:
		NetworkTime.start()
		play_alone()


func _exit_tree() -> void:
	NetworkTime.stop()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if arena == null or not key.pressed or key.echo:
		return
	var is_over: bool = arena.spa.phase == Spa.Phase.DONE
	if key.keycode == KEY_ENTER and is_over and multiplayer.is_server():
		arena.spa.start_day(arena.spa.day + 1)
	var order: int = key.keycode - KEY_1
	if order >= 0 and order < Spa.HIRABLE.size():
		arena.hire(Spa.HIRABLE[order])


func play_alone() -> void:
	_begin([1], 0)
	# Sozinho já começa com um ajudante, na lavanderia (GDD, seção 3).
	arena.spa.add_helper(Helper.Task.LAUNDRY)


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
	session.ended.connect(_on_ended)
	session.peer_left.connect(_on_left)
	var port: int = options.get("--port", str(Session.PORT)).to_int()
	if options.has("--join"):
		session.join(options["--join"], port)
		return
	_players = clampi(options.get("--players", "2").to_int(), 2, Session.MAX_PLAYERS)
	session.capacity = _players
	NetworkTime.after_client_sync.connect(func(_id: int) -> void: _gather())
	if session.host(port) != OK:
		push_error("porta %d ocupada" % port)
		get_tree().quit(1)


## Quem hospeda começa quando a sala enche e todos acertaram o relógio.
func _gather() -> void:
	var crew: Array[int] = [1]
	crew.append_array(Array(multiplayer.get_peers()).filter(NetworkTime.is_client_synced))
	if arena != null or crew.size() < _players:
		return
	session.locked = true
	_begin.rpc(crew, 1)


func _on_left(id: int) -> void:
	if arena != null:
		arena.remove_player(id)


## Sem quem hospeda, cada um segue sozinho.
func _on_ended(reason: Session.Reason) -> void:
	# Fechar o jogo também encerra a sala, com a árvore já sendo desmontada.
	if reason == Session.Reason.LEFT:
		return
	notice = NOTICES[reason]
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
		return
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
