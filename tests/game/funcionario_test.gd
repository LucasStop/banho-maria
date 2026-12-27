extends GdUnitTestSuite

## Ajudante na cena (US-09): a tecla contrata e o objeto aparece na mão dele.

var main: Main
var spa: Spa


func before_test() -> void:
	main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(main)
	main.play_alone()
	spa = main.arena.spa


func test_number_key_hires() -> void:
	spa.money = 80
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_4
	key.pressed = true
	main._unhandled_key_input(key)
	spa.step_world(Bench.STEP)
	assert_int(spa.helpers[-1].task).is_equal(Helper.Task.CLEANING)
	assert_int(spa.money).is_equal(0)


func test_what_the_helper_holds_follows_the_helper() -> void:
	var towel: Thing = Bench.thing(spa, Thing.Kind.TOWEL)
	towel.give(Thing.Place.HAND, spa.helpers[0].id)
	main.arena._draw()
	var node: Node3D = main.arena._things[towel.id]
	var at: Vector2 = Vector2(node.position.x, node.position.z)
	assert_float(at.distance_to(spa.helpers[0].pos)).is_less(1.0)
