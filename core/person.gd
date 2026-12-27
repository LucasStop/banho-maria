class_name Person
extends Packed

## Um primo. Só o andar é previsto por quem joga; o que está na mão se pergunta ao
## `Spa`, porque o dono fica no objeto.

const HALF: float = 0.3

var id: int = 0
var pos: Vector2 = Vector2.ZERO
var speed: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.DOWN
var dash_for: float = 0.0
var rest_for: float = 0.0
var was_dashing: bool = false

## Comandos do passo.
var move: Vector2 = Vector2.ZERO
var dash: bool = false
var use: bool = false


func _init(in_id: int = 0) -> void:
	id = in_id


func fields() -> PackedStringArray:
	return ["id", "pos", "speed", "facing", "dash_for", "rest_for", "was_dashing"]


func step(delta: float, spa: Spa) -> void:
	var balance: Balance = spa.balance
	var want: Vector2 = move.limit_length()
	if not want.is_zero_approx():
		facing = want.normalized()
	dash_for = maxf(0.0, dash_for - delta)
	rest_for = maxf(0.0, rest_for - delta)
	if dash and not was_dashing and rest_for <= 0.0:
		dash_for = balance.dash_seconds
		rest_for = balance.dash_rest
	was_dashing = dash
	var held: Thing = spa.held_by(id)
	var is_loaded: bool = held != null and held.is_heavy()
	var goal: Vector2 = want * (balance.loaded_speed if is_loaded else balance.walk_speed)
	if dash_for > 0.0:
		goal = facing * balance.dash_speed
	var is_wet: bool = spa.wet.has(FloorGrid.cell_at(pos))
	speed = speed.move_toward(goal, (balance.wet_grip if is_wet else balance.grip) * delta)
	var to: Vector2 = spa.grid.slide(pos, speed * delta, HALF)
	speed = (to - pos) / delta
	pos = to
