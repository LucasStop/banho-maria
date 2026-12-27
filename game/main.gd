class_name Main
extends Node

## Cena principal. No protótipo o spa abre direto, sem menu: o dia começa sozinho,
## Enter abre o seguinte e 1, 2 e 3 contratam.

var arena: Arena
var view: PixelView = PixelView.new()

var _notes: Notes = Notes.new(view)
var _status: Label = Label.new()


func _ready() -> void:
	print("%s %s" % [_setting("name"), _setting("version")])
	add_child(view)
	add_child(_notes)
	add_child(_status)
	_status.position = Vector2(16, 8)
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", Color.BLACK)
	NetworkTime.start()
	play_alone()


func _exit_tree() -> void:
	NetworkTime.stop()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key.pressed and key.keycode == KEY_ENTER and arena.spa.phase == Spa.Phase.DONE:
		arena.spa.start_day(arena.spa.day + 1)
	var order: int = key.keycode - KEY_1
	if key.pressed and not key.echo and order >= 0 and order < Spa.HIRABLE.size():
		arena.hire(Spa.HIRABLE[order])


func play_alone() -> void:
	if arena != null:
		arena.free()
	var spa: Spa = Spa.new(load("res://data/balance.tres"), load("res://data/plan.tres"))
	spa.add_person(1)
	# Sozinho já começa com um ajudante, na lavanderia (GDD, seção 3).
	spa.add_helper(Helper.Task.LAUNDRY)
	spa.start_day(1)
	arena = Arena.new(spa)
	arena.notes = _notes
	view.world.add_child(arena)
	var middle: Vector2 = Vector2(spa.plan.size()) * FloorGrid.CELL / 2.0
	view.look_at_point(Blocks.at(middle, 0.5))


func _process(_delta: float) -> void:
	var spa: Spa = arena.spa
	var text: String = "Dia %d   %s   R$ %d" % [spa.day, _clock(spa), spa.money]
	if spa.phase == Spa.Phase.DONE:
		text = (
			"Fim do dia %d: %d atendidos, %d irritados, R$ %d. Enter abre o dia seguinte."
			% [spa.day, spa.served, spa.angry, spa.earned]
		)
	_status.text = text


func _clock(spa: Spa) -> String:
	var left: int = ceili(spa.clock)
	var text: String = "%d:%02d" % [left / 60, left % 60]
	return text if spa.phase == Spa.Phase.OPEN else "porta fechada, " + text


func _setting(key: String) -> String:
	return ProjectSettings.get_setting("application/config/" + key)
