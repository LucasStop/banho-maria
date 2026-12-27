class_name Pings
extends Node

## Lugares apontados. Filho de `Main` com nome fixo, para a rede o achar. Quem aponta
## pede a quem hospeda, que confere e repassa a quem joga. Cada pessoa tem um lugar por
## vez, e ninguém muda o spa com isso.

signal pinged(id: int)

const RING_LIFT: float = 0.06

## Quem apontou e onde, no plano das regras.
var spots: Dictionary[int, Vector2] = {}

var _main: Main
var _left: Dictionary[int, float] = {}
var _rings: Dictionary[int, MeshInstance3D] = {}
## Só em quem hospeda: quando cada um pode apontar de novo, em milissegundos.
var _next_at: Dictionary[int, int] = {}


func _init(main: Main) -> void:
	name = "Pings"
	_main = main


func clear() -> void:
	for id: int in spots.keys():
		_remove(id)
	_next_at.clear()


func _unhandled_input(event: InputEvent) -> void:
	if PlayerInput.blocked or not event.is_action_pressed(&"point"):
		return
	var me: Player = _main.arena.mine()
	if me == null:
		return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		var ray: Array[Vector3] = _main.view.ray_at((event as InputEventMouseButton).position)
		var spot: Vector3 = ray[0] - ray[1] * (ray[0].y / ray[1].y)
		point(Vector2(spot.x, spot.z))
		return
	# Sem mouse, aponta à frente de quem joga.
	point(me.person.pos + me.person.facing * _main.arena.spa.balance.ping_distance)


func point(at: Vector2) -> void:
	if multiplayer.is_server():
		_accept(1, at)
	else:
		_ask.rpc_id(1, at)


@rpc("any_peer", "reliable")
func _ask(at: Vector2) -> void:
	if multiplayer.is_server():
		_accept(multiplayer.get_remote_sender_id(), at)


## O pedido vem da rede: só vale de quem joga, dentro do spa e sem pressa.
func _accept(id: int, at: Vector2) -> void:
	var spa: Spa = _main.arena.spa
	var floor_size: Vector2 = Vector2(spa.plan.size()) * FloorGrid.CELL
	if not at.is_finite() or not _plays(id) or not Rect2(Vector2.ZERO, floor_size).has_point(at):
		return
	var now: int = Time.get_ticks_msec()
	if now < _next_at.get(id, 0):
		return
	_next_at[id] = now + int(spa.balance.ping_every * 1000.0)
	for player: Player in _main.arena.players:
		if player.person.id != 1:
			_show.rpc_id(player.person.id, id, at)
	_show(id, at)


@rpc("authority", "reliable")
func _show(id: int, at: Vector2) -> void:
	# O dia pode ter acabado no caminho, ou quem apontou ter saído.
	if not _plays(id):
		return
	_remove(id)
	spots[id] = at
	_left[id] = _main.arena.spa.balance.ping_seconds
	_rings[id] = _ring()
	_main.arena.add_child(_rings[id])
	_rings[id].position = Blocks.at(at, RING_LIFT)
	_main.arena.effects.ring(&"ping")
	pinged.emit(id)


func _process(delta: float) -> void:
	for id: int in spots.keys():
		_left[id] -= delta
		if _left[id] <= 0.0 or not _plays(id):
			_remove(id)


func _plays(id: int) -> bool:
	return _main.arena.player_with(id) != null


func _remove(id: int) -> void:
	# O anel vive na cena do spa e some com ela.
	if _rings.has(id) and is_instance_valid(_rings[id]):
		_rings[id].queue_free()
	_rings.erase(id)
	spots.erase(id)
	_left.erase(id)


static func _ring() -> MeshInstance3D:
	var shape: TorusMesh = TorusMesh.new()
	shape.inner_radius = 0.4
	shape.outer_radius = 0.6
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("#F2C14E")
	shape.material = paint
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = shape
	ring.scale.y = 0.3
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ring
