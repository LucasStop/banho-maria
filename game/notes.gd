class_name Notes
extends Control

## Textos do protótipo por cima do spa, na resolução da janela: a 360 linhas não dá
## para ler. Vale para a fase cinza; depois, balões com figura.

var view: PixelView

## [lugar no mundo, texto, tamanho] do quadro atual.
var _lines: Array[Array] = []


func _init(in_view: PixelView) -> void:
	view = in_view
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func say(at: Vector3, text: String, size_at_720: int = 18) -> void:
	if text != "":
		_lines.append([at, text, size_at_720])


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var scale_up: float = get_viewport_rect().size.y / 720.0
	for line: Array in _lines:
		var size_now: int = roundi(line[2] * scale_up)
		var wide: float = font.get_string_size(line[1], 0, -1, size_now).x
		var at: Vector2 = view.on_screen(line[0]) - Vector2(wide / 2.0, 0)
		var pen: RID = get_canvas_item()
		font.draw_string_outline(pen, at, line[1], 0, -1, size_now, size_now / 3, Color.BLACK)
		font.draw_string(pen, at, line[1], 0, -1, size_now, Color.WHITE)
	_lines.clear()
