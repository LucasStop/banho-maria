class_name UiKit
extends RefCounted

## Peças pequenas que toda tela usa. Cor, fonte e espaço vêm do tema; o que o tema
## não guarda (larguras e tamanhos) está aqui.

const DIALOG_WIDTH: float = 900.0
const PAUSE_WIDTH: float = 760.0
## Margem de segurança dos dois lados da tela.
const MARGINS: float = 96.0
const ICON: float = 32.0
const ICON_LARGE: float = 48.0
## Botões que desfazem ou voltam.
const BACK_KEYS: Array[String] = ["COMMON_BACK", "PAUSE_RESUME", "LEAVE_STAY", "RESTART_KEEP"]


static func button(key: String, action: Callable, variation: StringName = &"") -> Button:
	var made: Button = Button.new()
	made.text = key
	made.theme_type_variation = variation
	on_press(made, action, &"back" if key in BACK_KEYS else &"confirm")
	return made


static func on_press(made: Button, action: Callable, sound: StringName = &"confirm") -> void:
	# Antes da ação, que pode fechar a tela.
	made.pressed.connect(UiSound.ring.bind(sound))
	made.pressed.connect(action)


static func column(variation: StringName = &"Column") -> VBoxContainer:
	var made: VBoxContainer = VBoxContainer.new()
	made.theme_type_variation = variation
	return made


## Texto que não quebra de linha.
static func one_line(key: String, args: Array = [], variation: StringName = &"") -> UiLabel:
	var made: UiLabel = UiLabel.new(key, args, variation)
	made.autowrap_mode = TextServer.AUTOWRAP_OFF
	return made


## Área segura da tela, com o que se puser nela centrado.
static func safe_area(parent: Control) -> CenterContainer:
	var margin: MarginContainer = MarginContainer.new()
	margin.theme_type_variation = &"ScreenMargin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(margin)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(center)
	return center


## Painel com a faixa de azulejo, centrado na área segura, dentro de `parent`. Nunca passa da
## largura da tela. Devolve a coluna de dentro.
static func panel(parent: Control, width: float, variation: StringName = &"") -> VBoxContainer:
	var inside: VBoxContainer = poster(safe_area(parent), variation)
	var box: PanelContainer = inside.get_parent()
	var fit: Callable = func() -> void:
		box.custom_minimum_size.x = minf(width, parent.size.x - MARGINS)
	parent.resized.connect(fit)
	fit.call()
	return inside


## Só o painel com a faixa, para quem cuida do lugar. Devolve a coluna de dentro.
static func poster(parent: Control, variation: StringName = &"") -> VBoxContainer:
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = variation
	parent.add_child(box)
	var inside: VBoxContainer = column()
	box.add_child(inside)
	box.add_child(Tiles.new())
	return inside


## Dinheiro como se escreve aqui: "R$ 1.234".
static func cash(amount: int) -> String:
	var digits: String = str(amount)
	for at: int in range(digits.length() - 3, 0, -3):
		digits = digits.insert(at, ".")
	return "R$ " + digits
