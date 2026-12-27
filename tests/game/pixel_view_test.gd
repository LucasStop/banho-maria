extends GdUnitTestSuite

## O spa inteiro aparece em qualquer formato de janela (DESIGN.md §3).

const WINDOWS: Array[Vector2i] = [
	Vector2i(1920, 1080),
	Vector2i(1800, 1169),
	Vector2i(1440, 1080),
	Vector2i(1366, 768),
	Vector2i(1280, 720),
	Vector2i(1280, 1024),
	Vector2i(1470, 956),
	Vector2i(2560, 1080),
	Vector2i(3840, 2160),
]
const WALLS: float = 0.6
## Coluna do HUD com o texto a 150%: 294 pontos em 1080 linhas (design/prototypes).
const HUD: float = 98.0


func test_the_whole_spa_fits_in_every_window() -> void:
	var plan: Plan = load("res://data/plan.tres")
	var pixel: float = PixelView.HEIGHT_IN_METERS / PixelView.LINES
	# A última coluna da planta é a da porta, fora da casa.
	var wide: float = (plan.size().x - 1) * FloorGrid.CELL + WALLS + HUD * pixel
	for window: Vector2i in WINDOWS:
		var zoom: int = PixelView.zoom_for(window)
		var meters: float = window.x / float(zoom) * pixel
		assert_float(meters).override_failure_message(str(window)).is_greater_equal(wide)
		assert_int(window.y / zoom).is_greater_equal(PixelView.LINES)
