class_name Tiles
extends Control

## Faixa de azulejo rosa e verde-água, o enfeite da marca. No painel pinta sobre a
## borda, dentro do respiro que o tema deixa em cima; `on_screen` a põe no alto da tela.

const PANEL_HEIGHT: float = 44.0
const SCREEN_HEIGHT: float = 64.0
## Parte da altura em que começa e termina o verde-água.
const BAND: Vector2 = Vector2(0.38, 0.62)
const TILE: float = 48.0
const GROUT: float = 4.0
const LINE: float = 3.0
const CORNER: int = 16

var _is_panel: bool = true


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Fundo liso com a faixa no alto, das telas que cobrem o spa inteiro.
static func on_screen() -> Panel:
	var plain: Panel = Panel.new()
	plain.theme_type_variation = &"Plain"
	plain.set_anchors_preset(Control.PRESET_FULL_RECT)
	plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band: Tiles = strip(SCREEN_HEIGHT)
	band.set_anchors_preset(Control.PRESET_TOP_WIDE)
	plain.add_child(band)
	return plain


## Faixa sozinha, da largura de onde estiver.
static func strip(height: float) -> Tiles:
	var band: Tiles = Tiles.new()
	band._is_panel = false
	band.custom_minimum_size.y = height
	return band


func _draw() -> void:
	var area: Rect2 = Rect2(Vector2.ZERO, size)
	if _is_panel:
		var owner_box: Control = get_parent()
		var margin: StyleBox = owner_box.get_theme_stylebox(&"panel")
		area.position = -Vector2(margin.get_margin(SIDE_LEFT), margin.get_margin(SIDE_TOP))
		area.size = Vector2(owner_box.size.x, PANEL_HEIGHT)
	var corner: int = CORNER if _is_panel else 0
	draw_style_box(_box(&"rose", corner), area)
	var top: float = area.position.y + area.size.y * BAND.x
	var high: float = area.size.y * (BAND.y - BAND.x)
	var tint: Color = get_theme_color(&"highlight", &"Tokens")
	draw_rect(Rect2(area.position.x, top, area.size.x, high), tint)
	var grout: Color = get_theme_color(&"background", &"Tokens")
	var x: float = TILE - GROUT
	# Perto do canto redondo a linha sairia do painel.
	while x < area.size.x - corner:
		draw_rect(Rect2(area.position + Vector2(x, 0), Vector2(GROUT, area.size.y)), grout)
		x += TILE
	var frame: StyleBoxFlat = _box(&"outline", corner)
	frame.border_color = frame.bg_color
	frame.draw_center = false
	frame.border_width_bottom = int(LINE)
	if _is_panel:
		frame.set_border_width_all(int(LINE))
	draw_style_box(frame, area)


func _box(token: StringName, corner: int) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = get_theme_color(token, &"Tokens")
	made.corner_radius_top_left = corner
	made.corner_radius_top_right = corner
	return made
