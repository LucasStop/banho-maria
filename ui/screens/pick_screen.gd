class_name PickScreen
extends UiScreen

## T02: primo e dificuldade, antes de começar um spa.

const WIDTH: float = 1640.0
## Na ordem de `Balance.level_patience`.
const LEVELS: Array[Array] = [[0, "LEVEL_EASY"], [1, "LEVEL_MEDIUM"], [2, "LEVEL_HARD"]]
const LEVEL_TEXTS: Array[String] = ["LEVEL_EASY_TEXT", "LEVEL_MEDIUM_TEXT", "LEVEL_HARD_TEXT"]

var cards: Array[WhoCard] = []
var levels: Segmented
var start_button: Button

var _cousin: int = Options.current.cousin
var _level_text: UiLabel


func build() -> void:
	add_child(Tiles.on_screen())
	var inside: VBoxContainer = UiKit.panel(self, WIDTH)
	inside.add_child(_left(UiLabel.new("PICK_TITLE", [], &"TitleLabel")))
	var row: HBoxContainer = HBoxContainer.new()
	inside.add_child(row)
	for cousin: int in Player.COUSINS.size():
		var card: WhoCard = WhoCard.new(cousin)
		UiKit.on_press(card, choose.bind(cousin))
		cards.append(card)
		row.add_child(card)
	inside.add_child(_left(UiLabel.new("PICK_SAME", [], &"MutedLabel")))
	var bottom: HBoxContainer = HBoxContainer.new()
	inside.add_child(bottom)
	_add_level(bottom)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(actions)
	actions.add_child(UiKit.button("COMMON_BACK", back))
	start_button = UiKit.button("PICK_START", _start, &"PrimaryButton")
	actions.add_child(start_button)
	choose(_cousin)


func main_focus() -> Control:
	return start_button


func back() -> bool:
	ui.go(&"menu")
	return true


func choose(cousin: int) -> void:
	_cousin = cousin
	for card: WhoCard in cards:
		card.show_chosen(card.cousin == cousin)


func _add_level(bottom: HBoxContainer) -> void:
	var inside: VBoxContainer = UiKit.column(&"TightColumn")
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(inside)
	inside.add_child(_left(UiLabel.new("PICK_LEVEL")))
	levels = Segmented.new(LEVELS, Office.MEDIUM)
	levels.chosen.connect(_show_level)
	var row: HBoxContainer = HBoxContainer.new()
	inside.add_child(row)
	row.add_child(levels)
	levels.keep_in_line()
	_level_text = _left(UiLabel.new("", [], &"MutedLabel"))
	_level_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_level_text)
	_show_level(Office.MEDIUM)


func _show_level(level: int) -> void:
	_level_text.show_text(LEVEL_TEXTS[level])


func _start() -> void:
	ui.main.start_over(_cousin, levels.value)


func _left(label: UiLabel) -> UiLabel:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label
