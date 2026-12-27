class_name ResultScreen
extends UiScreen

## T06, primeiro passo: como foi o dia. Quem hospeda continua para o escritório e leva
## todo mundo junto.

const WIDTH: float = 1100.0
const ICON: float = 64.0
const TAG_ICON: float = 32.0
## Quem apertava pegar ou usar quando o dia acabou não pula o resultado sem ver.
const SHIELD_SECONDS: float = 0.6
## A partir de quantas toalhas sujas elas viram a confusão do dia.
const MANY_TOWELS: int = 4

var joke: UiLabel
var mess: UiLabel
var button: Button

var _spa: Spa
var _shield: float = SHIELD_SECONDS


func build() -> void:
	_spa = ui.main.arena.spa
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	inside.add_child(UiLabel.new("RESULT_TITLE", [_spa.day], &"DisplayLabel"))
	var line: Array = joke_of(_spa)
	joke = UiLabel.new(line[0], line[1])
	inside.add_child(joke)
	var row: HBoxContainer = HBoxContainer.new()
	inside.add_child(row)
	_add_card(row, "feliz", "RESULT_SERVED", str(_spa.served))
	_add_card(row, "bravo", "RESULT_ANGRY", str(_spa.angry))
	_add_card(row, "dinheiro", "RESULT_EARNED", UiKit.cash(_spa.earned))
	var tag: PanelContainer = PanelContainer.new()
	tag.theme_type_variation = &"Tag"
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(tag)
	var words: HBoxContainer = HBoxContainer.new()
	tag.add_child(words)
	words.add_child(PixelIcon.new("aviso", TAG_ICON))
	line = mess_of(_spa)
	mess = UiKit.one_line(line[0], line[1])
	words.add_child(mess)
	var actions: HFlowContainer = UiKit.row()
	inside.add_child(actions)
	if multiplayer.is_server():
		button = UiKit.button("RESULT_NEXT", ui.main.open_office, &"PrimaryButton")
	else:
		actions.add_child(waiting_for_host("RESULT_WAIT"))
		button = UiKit.button("ROOM_LEAVE", ui.main.leave_day)
	actions.add_child(button)


func main_focus() -> Control:
	return button


func back() -> bool:
	if multiplayer.is_server():
		return false
	ui.main.leave_day()
	return true


func _input(event: InputEvent) -> void:
	if _shield > 0.0 and event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_shield -= delta
	if _spa.phase != Spa.Phase.DONE:
		ui.go(&"hud")
	elif ui.main.office_open:
		ui.go(&"office")


## A frase do dia e o que vai nela.
static func joke_of(spa: Spa) -> Array:
	if spa.angry > spa.served or spa.served == 0:
		return ["RESULT_JOKE_BAD", []]
	if spa.angry == 0:
		return ["RESULT_JOKE_PERFECT", []]
	return ["RESULT_JOKE_ONE" if spa.served == 1 else "RESULT_JOKE", [spa.served]]


## A maior confusão, da mais molhada à menos.
static func mess_of(spa: Spa) -> Array:
	var dirty: int = 0
	for thing: Thing in spa.things:
		dirty += int(thing.is_towel(Thing.State.USED))
	if spa.worst_spill >= spa.balance.spill_cells:
		return ["MESS_FLOOD", []]
	if dirty >= MANY_TOWELS:
		return ["MESS_TOWELS", [dirty]]
	if spa.worst_spill > 0:
		return ["MESS_SPILL", []]
	if spa.angry > 0:
		return ["MESS_ANGRY", []]
	return ["MESS_NONE", []]


func _add_card(row: HBoxContainer, icon_name: String, key: String, value: String) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var column: VBoxContainer = UiKit.column(&"TightColumn")
	card.add_child(column)
	column.add_child(PixelIcon.new(icon_name, ICON))
	column.add_child(UiLabel.new("", [value], &"HeadingLabel"))
	column.add_child(UiLabel.new(key))
