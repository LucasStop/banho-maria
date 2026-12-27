class_name MenuScreen
extends UiScreen

## T01: menu inicial, sobre o spa parado.

const LOGO: Texture2D = preload("res://assets/ui/logo-pt.png")
const LOGO_WIDTH: float = 760.0
## Parte da tela que o logo ocupa numa janela estreita.
const LOGO_PART: float = 0.46
const PANEL_WIDTH: float = 480.0
const LOGO_PADDING: float = 27.0
const GAP: int = 96
const MARGIN: float = 48.0

## "Jogar sozinho" ou, com spa guardado, "Continuar o spa".
var main_button: Button

var _saved: Dictionary
var _logo: TextureRect = TextureRect.new()


func build() -> void:
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", GAP)
	UiKit.safe_area(self).add_child(line)
	_add_logo(line)
	var inside: VBoxContainer = UiKit.poster(line)
	(inside.get_parent() as Control).custom_minimum_size.x = PANEL_WIDTH
	(inside.get_parent() as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_saved = SpaFile.read()
	if _saved.is_empty():
		main_button = UiKit.button("MENU_ALONE", ui.go.bind(&"pick"), &"PrimaryButton")
		inside.add_child(main_button)
	else:
		_add_saved(inside)
	inside.add_child(UiKit.button("MENU_FRIENDS", ui.go.bind(&"friends")))
	inside.add_child(UiKit.button("MENU_OPTIONS", ui.go.bind(&"options")))
	inside.add_child(UiKit.button("MENU_HELP", ui.go.bind(&"support")))
	inside.add_child(UiKit.button("MENU_QUIT", ui.main.quit))
	_add_version()


func main_focus() -> Control:
	return main_button


func _add_saved(inside: VBoxContainer) -> void:
	main_button = UiKit.button("MENU_CONTINUE", ui.main.play_alone, &"PrimaryButton")
	inside.add_child(main_button)
	var debts: int = (load("res://data/balance.tres") as Balance).debts.size()
	var facts: Array = [_saved["day"] + 1, UiKit.cash(_saved["money"]), _saved["paid"], debts]
	inside.add_child(UiLabel.new("MENU_SAVED", facts, &"CaptionLabel"))
	inside.add_child(UiKit.button("MENU_RESTART", ask_restart))


## Só confirma: o spa antigo é apagado quando o novo começa de verdade.
func ask_restart() -> void:
	var day: int = _saved["day"] + 1
	var box: UiDialog = UiDialog.new("RESTART_TITLE", "RESTART_TEXT", [day], Notice.Kind.WARNING)
	box.add_action("RESTART_KEEP", Callable(), &"PrimaryButton")
	box.add_action("RESTART_ERASE", ui.go.bind(&"pick"), &"DangerButton")
	ui.show_dialog(box)


func _add_logo(line: HBoxContainer) -> void:
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = &"LogoPanel"
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(box)
	# O arquivo não traz mipmaps, e reduzido sem eles o contorno serrilha.
	var image: Image = LOGO.get_image()
	image.generate_mipmaps()
	_logo.texture = ImageTexture.create_from_image(image)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	box.add_child(_logo)
	resized.connect(_fit_logo)
	_fit_logo()


func _fit_logo() -> void:
	var width: float = minf(LOGO_WIDTH, size.x * LOGO_PART) - 2.0 * LOGO_PADDING
	_logo.custom_minimum_size = Vector2(width, width * LOGO.get_height() / LOGO.get_width())


func _add_version() -> void:
	var tag: PanelContainer = PanelContainer.new()
	tag.theme_type_variation = &"Tag"
	add_child(tag)
	var version: String = ProjectSettings.get_setting("application/config/version")
	tag.add_child(UiKit.one_line("MENU_VERSION", [version], &"SmallLabel"))
	tag.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(MARGIN)
	)
	tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
