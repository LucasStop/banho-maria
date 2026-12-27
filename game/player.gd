class_name Player
extends Node3D

## Uma pessoa na cena: junta as regras de `Person`, os comandos e o netfox. O andar só
## muda em `simulate`, que a rede pode repetir; o resto é desenho.

const COLORS: Array[Color] = [
	Color(0.9, 0.9, 0.9), Color(0.68, 0.68, 0.68), Color(0.46, 0.46, 0.46), Color(0.28, 0.28, 0.28)
]
const HEIGHT: float = 1.5

var person: Person
var input: PlayerInput = PlayerInput.new()
var arena: Arena

## Estado enviado pela rede, num valor só.
var state: Array:
	get:
		return person.pack()
	set(value):
		person.unpack(value)

var _before: Vector2
var _now: Vector2


func _init(in_arena: Arena, in_person: Person, order: int) -> void:
	arena = in_arena
	person = in_person
	name = str(person.id)
	input.name = "Input"
	input.set_multiplayer_authority(person.id)
	input.tapped.connect(func(verb: int) -> void: arena.ask(self, verb))
	add_child(input)
	_add_body(COLORS[order % COLORS.size()])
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
	rotation.y = -person.facing.angle()


func _add_body(color: Color) -> void:
	var body: CapsuleMesh = CapsuleMesh.new()
	body.radius = Person.HALF
	body.height = HEIGHT
	var trunk: MeshInstance3D = Blocks.paint(body, color)
	trunk.position.y = HEIGHT / 2.0
	add_child(trunk)
	var nose: MeshInstance3D = Blocks.box(Vector3(0.25, 0.15, 0.3), Color.BLACK)
	nose.position = Vector3(Person.HALF, 1.1, 0)
	add_child(nose)
