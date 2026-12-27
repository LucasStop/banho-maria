extends SceneTree

## Desenha as texturas de repetição dos blocos: 32 x 32 pontos para 2 m de spa.
## Rodar: godot --headless --path . -s res://art/textures/generate.gd

const SIDE: int = 32
const FOLDER: String = "res://assets/textures/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_paint("azulejo", _floor_tile)
	_paint("azulejo_sala", _room_tile)
	_paint("parede", _wall)
	_paint("borda", _rim)
	_paint("terreno", _dirt)
	_paint("grama", _grass)
	quit()


func _paint(name: String, color_at: Callable) -> void:
	var image: Image = Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGB8)
	for y: int in SIDE:
		for x: int in SIDE:
			image.set_pixel(x, y, color_at.call(x, y))
	image.save_png(FOLDER + name + ".png")


## Sorteio fixo por ponto: a mesma textura sai igual em qualquer computador.
func _chance(x: int, y: int, seed_value: int) -> float:
	return float(hash(Vector3i(posmod(x, SIDE), posmod(y, SIDE), seed_value)) % 1000) / 1000.0


## Corredor: creme claro com um losango pequeno, para os objetos sobressaírem.
func _floor_tile(x: int, y: int) -> Color:
	if x % 16 == 0 or y % 16 == 0:
		return Color("#E3D3BD")
	if absi(x % 16 - 8) + absi(y % 16 - 8) <= 1:
		return Color("#9FD3C8")
	return Color("#F6E9D6") if _chance(x / 16, y / 16, 1) > 0.5 else Color("#FAEFDF")


func _room_tile(x: int, y: int) -> Color:
	if x % 8 == 0 or y % 8 == 0:
		return Color("#CBEBE3")
	return Color("#8CCEC1") if (x / 8 + y / 8) % 2 == 0 else Color("#A9DDD2")


## Parede em pé: azulejo rosa, com uma faixa verde-água a cada metro.
func _wall(x: int, y: int) -> Color:
	if y % 16 in [6, 7, 8]:
		return Color("#FFF6E9") if (x + y) % 4 == 0 else Color("#5FB7A8")
	if y % 16 in [5, 9] or x % 8 == 0 or y % 8 == 1:
		return Color("#FBD9DC")
	return Color("#F2A7B0")


func _rim(_x: int, _y: int) -> Color:
	return Color("#FFF6E9")


func _dirt(x: int, y: int) -> Color:
	if _chance(x / 2, y / 2, 2) > 0.9:
		return Color("#A9805A")
	if _chance(x, y, 3) > 0.95:
		return Color("#E3C49A")
	return Color("#C9A173")


func _grass(x: int, y: int) -> Color:
	if _chance(x, y, 4) > 0.94:
		return Color("#BFE3A0")
	return Color("#8CC58A") if _chance(x / 2, y / 2, 5) > 0.88 else Color("#A3D39C")
