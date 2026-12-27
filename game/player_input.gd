class_name PlayerInput
extends Node

## Comandos de uma pessoa. Pertence a quem joga; o resto é de quem hospeda.

## Um toque em pegar ou usar. O alvo é escolhido na hora, com o que se vê na tela.
signal tapped(verb: int)

const TAPS: Dictionary[StringName, Spa.Verb] = {
	&"grab": Spa.Verb.GRAB, &"use": Spa.Verb.USE, &"build": Spa.Verb.BUILD
}

var move: Vector2 = Vector2.ZERO
var dash: bool = false
## Segurar usar, para o pano.
var use: bool = false

var _taps: Dictionary[StringName, bool] = {}


func _ready() -> void:
	Controls.register()
	set_process(is_multiplayer_authority())
	if is_multiplayer_authority():
		NetworkTime.before_tick_loop.connect(gather)


## Guarda o toque até o próximo passo da rede, que é mais lento que a tela.
func _process(_delta: float) -> void:
	for action: StringName in [&"grab", &"use", &"dash", &"build"]:
		if Input.is_action_just_pressed(action):
			_taps[action] = true


func gather() -> void:
	move = Input.get_vector(&"left", &"right", &"up", &"down")
	dash = _taps.has(&"dash") or Input.is_action_pressed(&"dash")
	use = Input.is_action_pressed(&"use")
	for action: StringName in TAPS:
		if _taps.has(action):
			tapped.emit(TAPS[action])
	_taps.clear()
