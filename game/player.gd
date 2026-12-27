class_name Player
extends Node3D

## Uma pessoa na cena: junta as regras de `Person`, os comandos e o netfox. O andar só
## muda em `simulate`, que a rede pode repetir; o resto é desenho.

## Os primos: o número de cada um vale na escolha, nas opções e na rede.
const COUSINS: PackedStringArray = ["prancheta", "bermuda", "galocha", "gravata"]
## Mais devagar que isto, em metros por segundo, é estar parado.
const STILL: float = 0.3

var person: Person
var cousin: int
var input: PlayerInput = PlayerInput.new()
var arena: Arena

## Estado enviado pela rede, num valor só.
var state: Array:
	get:
		return person.pack()
	set(value):
		person.unpack(value)

var _body: Body
var _before: Vector2
var _now: Vector2


func _init(in_arena: Arena, in_person: Person, in_cousin: int) -> void:
	arena = in_arena
	person = in_person
	cousin = in_cousin
	name = str(person.id)
	input.name = "Input"
	input.set_multiplayer_authority(person.id)
	input.tapped.connect(func(verb: int) -> void: arena.ask(self, verb))
	add_child(input)
	_body = Body.new(COUSINS[cousin])
	add_child(_body)
	var sync: RollbackSynchronizer = RollbackSynchronizer.new()
	sync.root = self
	# Cada um prevê só o próprio (ADR 0002): os outros chegam prontos de quem hospeda.
	sync.enable_input_broadcast = false
	sync.state_properties = [":state"]
	sync.input_properties = ["Input:move", "Input:dash", "Input:use"]
	add_child(sync)


func _ready() -> void:
	_now = person.pos
	_before = _now


func _rollback_tick(delta: float, _tick: int, _is_fresh: bool) -> void:
	if not arena.halted:
		simulate(delta)


func simulate(delta: float) -> void:
	person.move = input.move
	person.dash = input.dash
	person.use = input.use
	arena.spa.step_person(person, delta)


func note_place(seconds: float) -> void:
	_before = _now
	var speed: float = arena.spa.balance.walk_speed
	if person.dash_for > 0.0 or person.speed.length() > speed:
		speed = arena.spa.balance.dash_speed
	_now = Arena.ease_to(_now, person.pos, speed * seconds)


func show_at(fraction: float) -> void:
	position = Blocks.at(_before.lerp(_now, fraction))
	_body.look(person.facing)
	_body.pose(_pose())


func _pose() -> String:
	var spa: Spa = arena.spa
	var is_moving: bool = person.speed.length() > STILL
	if person.use and (Reach.puddle_of(spa, person).x >= 0 or Reach.labor_of(spa, person) >= 0):
		return "use"
	if spa.held_by(person.id) != null:
		return "carry" if is_moving else "hold"
	return "walk" if is_moving else "idle"
