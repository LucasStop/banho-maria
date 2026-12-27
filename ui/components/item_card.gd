class_name ItemCard
extends Button

## Uma opção com ícone, nome e uma linha que explica: sala, terreno ou ajudante. Em pé,
## o ícone fica em cima e só há a linha pequena.

const SIDE: float = 56.0
const SIDE_TALL: float = 48.0
const MARK: float = 36.0
const GAP: int = 16
const PADDING: Vector2i = Vector2i(20, 10)
const PADDING_TALL: Vector2i = Vector2i(6, 12)

var title: UiLabel
var note: UiLabel = UiLabel.new("", [""], &"SmallLabel")
## Só deitado.
var mark: PixelIcon

var _icon: PixelIcon
var _inside: MarginContainer = MarginContainer.new()


func _init(title_key: String, is_tall: bool = false) -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	var padding: Vector2i = PADDING_TALL if is_tall else PADDING
	for side: String in ["left", "right"]:
		_inside.add_theme_constant_override("margin_" + side, padding.x)
	for side: String in ["top", "bottom"]:
		_inside.add_theme_constant_override("margin_" + side, padding.y)
	add_child(_inside)
	_icon = PixelIcon.new("", SIDE_TALL if is_tall else SIDE)
	if is_tall:
		var column: VBoxContainer = UiKit.column(&"TightColumn")
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		_inside.add_child(column)
		column.add_child(_icon)
		column.add_child(note)
	else:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", GAP)
		_inside.add_child(row)
		row.add_child(_icon)
		var words: VBoxContainer = VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		title = UiKit.left(UiLabel.new(title_key))
		words.add_child(title)
		words.add_child(UiKit.left(note))
		mark = PixelIcon.new("ok", MARK)
		mark.hide()
		row.add_child(mark)
	for part: Node in _inside.find_children("*", "Control", true, false):
		(part as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O botão não cresce com o que tem dentro.
	_inside.minimum_size_changed.connect(_fit)


## O que falta de dinheiro vem em vermelho, além de escrito.
func show_state(icon_name: String, is_picked: bool, is_off: bool, is_short: bool = false) -> void:
	_icon.texture = Balloon.picture(icon_name)
	theme_type_variation = &"PickedButton" if is_picked else &""
	disabled = is_off
	if title != null:
		title.theme_type_variation = &"MutedLabel" if is_off and not is_picked else &""
	# Vermelho sobre o verde da escolhida não se lê.
	if is_short and not is_picked:
		note.theme_type_variation = &"SmallDangerLabel"
	else:
		note.theme_type_variation = &"SmallLabel" if is_picked or title == null else &"CaptionLabel"


func _fit() -> void:
	custom_minimum_size.y = _inside.get_combined_minimum_size().y
