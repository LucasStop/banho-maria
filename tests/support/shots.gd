extends Node

## Abre o jogo numa janela com o robô atendendo, grava imagens e mede os quadros:
## `godot --path . res://tests/support/shots.tscn -- <pasta> [segundos] [dia] [terreno]`.
## Com terreno, começa a obra de uma sauna nele. Dia 0 é um dia curto, jogado até o fim.

## Quadro que passa disto é atraso visível, a 60 por segundo.
const LATE: float = 0.025
const SKIP: int = 5

var _main: Main
var _worker: Worker
var _left: float = 40.0
var _shots: int = 0
var _skip: int = 60
var _frames: PackedFloat32Array = []


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_left = args[1].to_float() if args.size() > 1 else _left
	SpaFile.path = ""
	Options.path = ""
	_main = load("res://game/main.tscn").instantiate()
	add_child(_main)
	# Abrir o jogo aplica as opções, e a de fábrica é em janela.
	Options.current.fullscreen = OS.get_cmdline_args().has("--fullscreen")
	Options.current.apply()
	_main.play_alone()
	if args.size() > 2:
		var day: int = args[2].to_int()
		if day == 0:
			Bench.short_day(_main.arena.spa, _left - 25.0)
		else:
			_main.arena.spa.start_day(day)
	if args.size() > 3:
		_main.arena.spa.money = 80
		_main.arena.spa.paid = 1
		Works.start(_main.arena.spa, Room.Kind.SAUNA, args[3].to_int())
		# Acaba logo, para a sauna sair na imagem.
		_main.arena.spa.work_left = 25.0
	var input: PlayerInput = _main.arena.players[0].input
	NetworkTime.before_tick_loop.disconnect(input.gather)
	_worker = Worker.new(_main.arena.spa, 1)
	NetworkTime.before_tick.connect(_play)


func _play(_delta: float, _tick: int) -> void:
	var plan: Array = _worker.think()
	var input: PlayerInput = _main.arena.players[0].input
	input.move = plan[0]
	input.use = plan[3]
	if plan[1] >= 0:
		_main.arena.spa.asks.append([1, plan[1], plan[2]])


func _process(delta: float) -> void:
	_skip -= 1
	if _skip < 0:
		_frames.append(delta)
	_left -= delta
	if fmod(_left, 4.0) < delta:
		_shoot()
	if _left <= 0.0:
		_report()
		get_tree().quit()


func _shoot() -> void:
	_shots += 1
	_skip = SKIP
	var folder: String = OS.get_cmdline_user_args()[0]
	get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [folder, _shots])


func _report() -> void:
	var total: float = 0.0
	var late: int = 0
	for frame: float in _frames:
		total += frame
		late += int(frame > LATE)
	var spa: Spa = _main.arena.spa
	var end: Array = [Spa.Phase.find_key(spa.phase), spa.served, spa.angry, spa.problem()]
	print("dia %s, %d atendidos, %d irritados, problema: '%s'" % end)
	print("%.1f quadros por segundo, %d atrasados" % [_frames.size() / total, late])
