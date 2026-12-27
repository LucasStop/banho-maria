class_name Music
extends AudioStreamPlayer

## O rádio do spa: uma faixa no dia aberto e outra no resto. No último minuto a do dia
## acelera (GDD, seção 9). Lê só o estado, então toca igual em todos os computadores.

const PATH: String = "res://assets/audio/music/%s.ogg"
## A música foi gravada mais alta que os efeitos.
const LEVEL: float = -9.0
const FADE: float = 0.6
## Quanto a faixa corre a mais quando o relógio chega a zero.
const RUSH: float = 0.25

var track: StringName = &""

var _main: Main
var _fade: Tween


func _init(main: Main) -> void:
	_main = main
	bus = &"Music"
	volume_db = LEVEL


func _process(_delta: float) -> void:
	var spa: Spa = _main.arena.spa
	var is_day: bool = not _main.arena.players.is_empty() and spa.phase != Spa.Phase.DONE
	change(&"dia" if is_day else &"menu")
	if is_day:
		pitch_scale = pace(spa)


## De 1 no começo do último minuto até o máximo quando a porta fecha, e fica nele.
static func pace(spa: Spa) -> float:
	if spa.phase == Spa.Phase.CLOSING:
		return 1.0 + RUSH
	return 1.0 + RUSH * clampf(1.0 - spa.clock / News.LAST, 0.0, 1.0)


func change(to: StringName) -> void:
	if to == track:
		return
	track = to
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	if playing:
		_fade.tween_property(self, "volume_db", -60.0, FADE)
	_fade.tween_callback(_start)


func _start() -> void:
	stop()
	volume_db = LEVEL
	pitch_scale = 1.0
	stream = load(PATH % track)
	play()
