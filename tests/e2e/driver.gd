extends Node

## Joga uma instância do `two_players.py`: abre `main.gd` com um robô no lugar da
## pessoa, mede saltos, confere os objetos a cada estado e imprime em linhas `E2E` o
## que o script compara no fim do dia.
## `--e2e-seconds=N`, em quem hospeda, troca o dia 1 por um curto.
## `--e2e-days=N`, em todos, joga N dias seguidos.
## O convidado pede uma obra e uma contratação no meio do dia, e quem hospeda decide.
## `--e2e-jump`, em quem hospeda, leva o convidado até o balcão de uma vez, 3 m ou
## mais, para provar que o medidor pega.

## Depois do fim do dia, tempo para o último estado chegar a todos.
const SETTLE: float = 1.5
## Quem hospeda só abre o dia seguinte depois de todos anotarem o resultado.
const REST: float = 3.0
## Um dia inteiro tem 5 minutos, mais 1 de prazo.
const LIMIT: float = 420.0
## Os dois robôs disputam as mesmas tarefas e quem hospeda, sem atraso, chega antes.
## Ele começa estes passos depois, para o convidado ter trabalho em qualquer máquina.
const HOST_WAITS: int = 600
## Passos em que o convidado pede a obra e quem hospeda contrata.
const BUILD_AT: int = 60
const HIRE_AT: int = 120
## O bastante para as duas.
const PURSE: int = 160
## De quantos em quantos passos cada um aponta um lugar.
const PING_EVERY: int = 300
## Obra curta, para a sala nova abrir ainda no dia curto.
const WORK_SECONDS: float = 8.0

## Quadro mais lento que isto é anotado: um salto nele pode ser só a máquina.
const SLOW_USEC: int = 80000

var _main: Main
var _arena: Arena
var _worker: Worker
var _meter: JumpMeter = JumpMeter.new()
## Mede o estado antes da suavização: quanto a rede corrigiu de verdade.
var _raw: JumpMeter = JumpMeter.new()
var _age: float = 0.0
var _over_for: float = 0.0
var _alone_for: float = 0.0
var _is_done: bool = false
## Maior intervalo entre quadros, para saber se um salto veio de travada da máquina.
var _frame_usec: int = 0
var _last_usec: int = 0
var _ticks: int = 0
## Quantas vezes cada um pegou algo, e quanto passou de mão para o piso.
var _taken: Dictionary[int, int] = {}
var _holding: Dictionary[int, int] = {}
var _wrong: String = ""
var _is_alone: bool = false
var _jump_at: int = -1
var _code: String = ""
var _days: int = 1
var _seconds: float = 0.0
var _is_told: bool = false
var _is_up: bool = false
var _crowd: int = 0
## Quem este lado viu apontar.
var _pinged: Dictionary[int, bool] = {}


func _ready() -> void:
	SpaFile.path = ""
	Options.path = ""
	_main = load("res://game/main.tscn").instantiate()
	add_child(_main)
	# Depois de tudo: a medida é feita no que já foi desenhado.
	process_priority = 1000
	Engine.max_fps = 60
	_raw.drawn = false
	NetworkTime.before_tick_loop.connect(_play)
	NetworkTime.on_tick.connect(_check)
	_main.pings.pinged.connect(func(id: int) -> void: _pinged[id] = true)
	if OS.get_cmdline_user_args().has("--e2e-jump"):
		NetworkRollback.after_process_tick.connect(_inject_jump)


func _process(delta: float) -> void:
	_age += delta
	if not _is_up and _main.session != null and _main.session.is_open():
		_is_up = true
		print("E2E up")
	# A sala acabou, ou nem abriu: o jogo voltou ao menu com o motivo.
	if _main.ui.dialog != null:
		print("E2E notice ", _main.ui.dialog.title.text)
		set_process(false)
		if not _is_done:
			get_tree().quit(1)
		return
	if _main.room != null and _main.room.code != _code:
		_code = _main.room.code
		print("E2E code ", _code)
	if _is_done:
		# Quem hospeda sai por último: quem ficasse sem a sala falharia.
		_alone_for += delta if multiplayer.get_peers().is_empty() else 0.0
		if not multiplayer.is_server() or _alone_for > 1.0:
			_main.quit()
		return
	if _age > LIMIT:
		print("E2E FAIL tempo estourado")
		get_tree().quit(1)
		return
	if _arena == null and _main.arena.players.is_empty():
		return
	if _arena == null:
		_enter()
	_watch()
	if _arena.spa.phase != Spa.Phase.DONE:
		_over_for = 0.0
		_is_told = false
		return
	_over_for += delta
	if _over_for > SETTLE and not _is_told:
		_is_told = true
		_tell()
		_days -= 1
		if _days == 0:
			_finish()
	elif _over_for > REST and multiplayer.is_server():
		var next: int = Office.next_day(_arena.spa)
		Office.open_day(_arena.spa)
		if _seconds > 0.0:
			Bench.short_day(_arena.spa, _seconds, next)


func _enter() -> void:
	_arena = _main.arena
	var id: int = multiplayer.get_unique_id()
	for player: Player in _arena.players:
		if player.person.id == id:
			NetworkTime.before_tick_loop.disconnect(player.input.gather)
	_worker = Worker.new(_arena.spa, id)
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--e2e-seconds="):
			_seconds = argument.get_slice("=", 1).to_float()
		elif argument.begins_with("--e2e-days="):
			_days = argument.get_slice("=", 1).to_int()
	print("E2E day players=%d clock=%d" % [_arena.players.size(), _arena.spa.clock])
	if not multiplayer.is_server():
		return
	if _seconds > 0.0:
		Bench.short_day(_arena.spa, _seconds)
	_arena.spa.money = PURSE
	_arena.spa.paid = 1


func _watch() -> void:
	var now: int = Time.get_ticks_usec()
	if _last_usec > 0:
		_frame_usec = maxi(_frame_usec, now - _last_usec)
		if now - _last_usec > SLOW_USEC:
			# Com a hora do relógio, dá para ver se todos travaram juntos.
			var at: float = fmod(Time.get_unix_time_from_system(), 1000.0)
			var usual: String = "passo %d, %d salas" % [_ticks, _arena.spa.rooms.size()]
			print("E2E SLOW %d ms às %.2f, %s" % [(now - _last_usec) / 1000, at, usual])
		var elapsed: float = (now - _last_usec) / 1e6
		_meter.sample(_arena, elapsed)
		_raw.sample(_arena, elapsed)
	_last_usec = now
	for jump: String in _meter.jumps:
		print("E2E JUMP aos %.2f s: %s" % [_age, jump])
	_meter.jumps.clear()


func _play() -> void:
	if _arena == null or _is_done or _arena != _main.arena:
		return
	var me: Player = null
	for player: Player in _arena.players:
		if player.person.id == _worker.id:
			me = player
	# O jogo ainda aceita pedidos com o dia fechado. Sem parar tudo, cada lado anotaria
	# o resultado num instante diferente, e um objeto pego no meio pareceria erro de rede.
	var is_over: bool = _arena.spa.phase == Spa.Phase.DONE
	if multiplayer.is_server():
		_arena.halted = is_over
	if is_over:
		me.input.move = Vector2.ZERO
		me.input.use = false
		me.input.dash = false
		return
	if multiplayer.is_server() and _ticks < HOST_WAITS:
		return
	var plan: Array = _worker.think()
	me.input.move = plan[0]
	me.input.use = plan[3]
	# Corre de vez em quando, que é quando a previsão mais erra.
	me.input.dash = _ticks % 90 < 3
	# Um toque a cada 0,2 s, como gente, enquanto a resposta não chega.
	if plan[1] >= 0 and _ticks % 6 == 0:
		_main.link.ask(plan[1], plan[2])
	if _ticks % PING_EVERY == PING_EVERY / 2:
		_main.pings.point(me.person.pos)


## Em todo passo, dos dois lados: nenhum objeto repetido, perdido ou sem dono.
func _check(_delta: float, _tick: int) -> void:
	if _arena == null or _arena != _main.arena or _is_done:
		return
	_ticks += 1
	_grow()
	var spa: Spa = _arena.spa
	if not _is_alone and _crowd > 1 and spa.people.size() == 1:
		_is_alone = true
		print("E2E alone")
	if spa.people.size() != _crowd:
		_crowd = spa.people.size()
		print("E2E crowd %d" % _crowd)
	var wrong: String = spa.problem()
	if wrong != "" and wrong != _wrong:
		print("E2E FAIL ", wrong)
	_wrong = wrong
	for person: Person in spa.people:
		var held: Thing = spa.held_by(person.id)
		var number: int = held.id if held != null else 0
		if number != 0 and number != _holding.get(person.id, 0):
			_taken[person.id] = _taken.get(person.id, 0) + 1
		_holding[person.id] = number


func _grow() -> void:
	var spa: Spa = _arena.spa
	if multiplayer.is_server():
		spa.work_left = minf(spa.work_left, WORK_SECONDS)
		if _ticks == HIRE_AT:
			spa.hire(Helper.Task.LAUNDRY)
	elif multiplayer.get_unique_id() != spa.people[1].id:
		return
	elif _ticks == BUILD_AT:
		_main.link.ask(Spa.Verb.BUILD, Vector2i(Room.Kind.SAUNA, 2))


## Dentro da repetição da rede, e sempre no mesmo passo: fora dela, o lugar seria
## desfeito antes de alguém ver.
func _inject_jump(tick: int) -> void:
	if _arena == null or _arena != _main.arena or _arena.spa.people.size() < 2:
		return
	var guest: Person = _arena.spa.people[1]
	var desk: Vector2 = FloorGrid.middle(_arena.spa.desk())
	if _jump_at < 0 and _ticks > 150 and guest.pos.distance_to(desk) > 3.0:
		_jump_at = tick
	if tick == _jump_at:
		guest.pos = desk


func _spa_size() -> String:
	return " rooms=%d helpers=%d" % [_arena.spa.rooms.size(), _arena.spa.helpers.size()]


func _tell() -> void:
	var spa: Spa = _arena.spa
	var kept: Array = spa.things.map(
		func(one: Thing) -> Array: return [one.id, one.kind, one.state, one.place, one.holder]
	)
	var result: Array = [spa.served, spa.angry, spa.money, hash(kept)]
	print("E2E result served=%d angry=%d money=%d things=%d" % result, _spa_size())
	# O convidado que menos pegou: um só cujos pedidos não chegam já reprova.
	var guests: Array = (
		spa
		. people
		. filter(func(one: Person) -> bool: return one.id != 1)
		. map(func(one: Person) -> int: return _taken.get(one.id, 0))
	)
	print("E2E taken host=%d guest=%d" % [_taken.get(1, 0), guests.min() if guests else 0])


func _finish() -> void:
	_is_done = true
	var rtt: int = floori(NetworkTimeSynchronizer.rtt * 1000.0)
	print("E2E pings %d" % _pinged.size())
	print("E2E bytes %d" % _main.link.worst_bytes)
	var facts: Array = [_meter.worst, _raw.worst, rtt, floori(_frame_usec / 1000.0)]
	print("E2E done worst=%.3f raw=%.3f rtt_ms=%d frame_ms=%d" % facts)
