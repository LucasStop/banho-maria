class_name PlayerInput
extends Node

## Comandos de uma pessoa. Pertence a quem joga; o resto é de quem hospeda.

## Um toque em pegar ou usar. O alvo é escolhido na hora, com o que se vê na tela.
signal tapped(verb: int)

const ACTIONS: Array[StringName] = [&"grab", &"use", &"dash"]
const TAPS: Dictionary[StringName, Spa.Verb] = {&"grab": Spa.Verb.GRAB, &"use": Spa.Verb.USE}

## Com menu ou diálogo por cima, o personagem fica parado.
static var blocked: bool = false:
	set(value):
		if blocked and not value:
			_hold_over()
		blocked = value
## Botões que fecharam o menu e ainda estão apertados: só valem depois de soltos.
static var _stale: Dictionary[StringName, bool] = {}

var move: Vector2 = Vector2.ZERO
var dash: bool = false
## Segurar usar, para o pano.
var use: bool = false

var _is_on: bool = false
var _taps: Dictionary[StringName, bool] = {}


func _ready() -> void:
	Controls.register()
	set_process(is_multiplayer_authority())
	if is_multiplayer_authority():
		NetworkTime.before_tick_loop.connect(gather)


## Guarda o toque até o próximo passo da rede, que é mais lento que a tela.
func _process(_delta: float) -> void:
	for action: StringName in ACTIONS:
		if not Input.is_action_pressed(action):
			_stale.erase(action)
		elif not blocked and not _stale.has(action) and Input.is_action_just_pressed(action):
			_taps[action] = true


func gather() -> void:
	if blocked:
		move = Vector2.ZERO
		dash = false
		use = false
		_is_on = false
		_taps.clear()
		return
	move = Input.get_vector(&"left", &"right", &"up", &"down")
	dash = _taps.has(&"dash") or _is_down(&"dash")
	use = _is_on if _toggles() else _is_down(&"use")
	for action: StringName in TAPS:
		if _taps.has(action):
			tapped.emit(TAPS[action])
	_taps.clear()


## Pegar e largar desliga: o toque que valeu para outra coisa não passa para o pano.
func _toggles() -> bool:
	if _taps.has(&"grab"):
		_is_on = false
	elif _taps.has(&"use"):
		_is_on = not _is_on
	return Options.current.toggle_use


func _is_down(action: StringName) -> bool:
	return Input.is_action_pressed(action) and not _stale.has(action)


static func _hold_over() -> void:
	for action: StringName in ACTIONS:
		if Input.is_action_pressed(action):
			_stale[action] = true
