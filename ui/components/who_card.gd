class_name WhoCard
extends Button

## Um primo para escolher, na ordem de `Player.COUSINS`, que também dá nome ao ícone.

const NAMES: Array[String] = ["COUSIN_BERENICE", "COUSIN_JUCA", "COUSIN_DALVA", "COUSIN_OTAVIO"]
const TEXTS: Array[String] = [
	"COUSIN_BERENICE_TEXT", "COUSIN_JUCA_TEXT", "COUSIN_DALVA_TEXT", "COUSIN_OTAVIO_TEXT"
]
## Com artigo, para o meio da frase.
const CALLED: Array[String] = [
	"COUSIN_BERENICE_CALLED", "COUSIN_JUCA_CALLED", "COUSIN_DALVA_CALLED", "COUSIN_OTAVIO_CALLED"
]
const SIDE: float = 112.0
## Com o texto maior o ícone cede espaço.
const SIDE_SMALL: float = 64.0
const PADDING: int = 19

var cousin: int
var tag: UiLabel
## Com o texto maior, cede o lugar a um aviso.
var text_label: UiLabel

var _badge_icon: PixelIcon = PixelIcon.new("ok")
var _lock_icon: PixelIcon = PixelIcon.new("cadeado")
var _inside: MarginContainer = MarginContainer.new()
var _tag_box: PanelContainer = PanelContainer.new()


func _init(in_cousin: int) -> void:
	cousin = in_cousin
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inside.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		_inside.add_theme_constant_override("margin_" + side, PADDING)
	add_child(_inside)
	var column: VBoxContainer = UiKit.column(&"TightColumn")
	_inside.add_child(column)
	var is_big: bool = Options.current.text_scale <= 1.25
	column.add_child(PixelIcon.new(Player.COUSINS[cousin], SIDE if is_big else SIDE_SMALL))
	column.add_child(UiLabel.new(NAMES[cousin], [], &"CardLabel"))
	text_label = UiLabel.new(TEXTS[cousin], [], &"SmallLabel")
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(text_label)
	_tag_box.theme_type_variation = &"Tag"
	_tag_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_tag_box)
	var badge: HBoxContainer = HBoxContainer.new()
	_tag_box.add_child(badge)
	badge.add_child(_badge_icon)
	badge.add_child(_lock_icon)
	tag = UiKit.one_line("PICK_CHOSEN", [], &"SmallLabel")
	badge.add_child(tag)
	for part: Node in _inside.find_children("*", "Control", true, false):
		(part as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# O botão não cresce com o que tem dentro.
	_inside.minimum_size_changed.connect(_fit)


## `key` é o texto da etiqueta de quem é meu. De outra pessoa, o cartão não se escolhe.
func show_state(is_mine: bool, is_taken: bool = false, key: String = "PICK_CHOSEN") -> void:
	theme_type_variation = &"CardButtonMine" if is_mine else &"CardButton"
	disabled = is_taken and not is_mine
	_badge_icon.visible = is_mine
	_lock_icon.visible = not is_mine
	tag.show_text(key if is_mine else "PICK_TAKEN")
	# A etiqueta só some da vista: os quatro cartões ficam alinhados.
	_tag_box.modulate.a = 1.0 if is_mine or is_taken else 0.0


func _fit() -> void:
	custom_minimum_size.y = _inside.get_combined_minimum_size().y
