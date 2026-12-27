extends Node

## Teste de arte (issue #12): uma prima, um cliente, a banheira e um terreno em obra,
## na planta do jogo. Cena solta, sem regra. Com `-- PASTA` grava as capturas e sai.

const MODELS: String = "res://assets/models/"
const TEXTURES: String = "res://assets/textures/"
const CELL: float = FloorGrid.CELL
const WALL: float = 0.3
const STATIONS: Dictionary[String, String] = {
	"W": "tanque", "V": "varal", "H": "prateleira", "C": "balcao"
}

var _view: PixelView = PixelView.new()
var _plan: Plan = load("res://data/plan.tres")
var _cousin: Node3D


func _ready() -> void:
	add_child(_view)
	_floor()
	_walls()
	_stations()
	_bath(0)
	_work(1)
	_people()
	var middle: Vector2 = Vector2(_plan.size()) * CELL / 2.0
	# O spa fica à esquerda: a coluna da direita é do HUD.
	_view.look_at_point(Blocks.at(middle, 0.5) + Vector3.RIGHT * 0.7)
	var folder: String = "".join(OS.get_cmdline_user_args())
	if folder == "":
		_play(_cousin, "hold")
		return
	for pose: String in ["hold", "walk", "carry", "use"]:
		var player: AnimationPlayer = _play(_cousin, pose)
		player.advance(0.12)
		player.pause()
		for frame: int in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, pose])
	get_tree().quit()


func _floor() -> void:
	var size: Vector2 = _house()
	_block(Blocks.at(size / 2.0, -0.12), Vector3(60, 1, 40), "grama", "grama")
	_block(Blocks.at(size / 2.0), Vector3(size.x, 0.4, size.y), "azulejo", "borda")
	_block(
		_middle([_plan.cells_of("D")[0]], -0.02) + Vector3(2, 0, 0),
		Vector3(5.5, 0.3, CELL),
		"azulejo",
		"borda"
	)
	for plot: int in Spa.PLOTS:
		var skin: String = "azulejo_sala" if plot == 0 else "terreno"
		_block(_middle(_plan.plot_cells(plot), 0.02), Vector3(3 * CELL, 0.1, 2 * CELL), skin, skin)


## O tamanho de dentro: a última coluna é a parede com a porta.
func _house() -> Vector2:
	return Vector2(_plan.size() - Vector2i.RIGHT) * CELL


## Casinha sem telhado: parede alta atrás, mureta nos lados e na frente.
func _walls() -> void:
	var size: Vector2 = _house()
	_block(
		Vector3(size.x / 2.0, 1.7, -WALL / 2.0),
		Vector3(size.x + 2.0 * WALL, 1.9, WALL),
		"borda",
		"parede"
	)
	_block(Vector3(-WALL / 2.0, 0.6, size.y / 2.0), Vector3(WALL, 0.8, size.y), "borda", "parede")
	_block(
		Vector3(size.x / 2.0, 0.35, size.y + WALL / 2.0),
		Vector3(size.x + 2.0 * WALL, 0.55, WALL),
		"borda",
		"parede"
	)
	var door: Vector2i = _plan.cells_of("D")[0]
	var right: float = door.x * CELL + WALL / 2.0
	var after: float = (door.y + 1) * CELL
	_block(
		Vector3(right, 0.6, door.y * CELL / 2.0),
		Vector3(WALL, 0.8, door.y * CELL),
		"borda",
		"parede"
	)
	_block(
		Vector3(right, 0.6, (after + size.y) / 2.0),
		Vector3(WALL, 0.8, size.y - after),
		"borda",
		"parede"
	)
	_model("placa", Vector3(size.x + 1.4, 0, after + 0.6))
	_model("planta", _middle([door + Vector2i.UP]) + Vector3(0.2, 0, 0))
	for cell: Vector2i in _plan.cells_of("#"):
		if cell.x < door.x and cell.y in [3, 4]:
			_model("planta", _middle([cell]))


func _stations() -> void:
	for letter: String in STATIONS:
		var cells: Array[Vector2i] = _plan.cells_of(letter)
		for column: int in _columns(cells):
			var mine: Array = cells.filter(func(at: Vector2i) -> bool: return at.x == column)
			_model(STATIONS[letter], _middle(mine))
	for cell: Vector2i in _plan.cells_of("R"):
		_model("banco", _middle([cell]))
	var shelf: Vector3 = _middle([_plan.cells_of("H")[0]], 0.8)
	for index: int in 2:
		_model("toalha", shelf + Vector3.UP * 0.24 * index)
	var counters: Array[Vector2i] = _plan.cells_of("C")
	_model("sais", _middle([counters[0]], 0.8))
	_model("pano", _middle([counters[1]], 0.8))
	_model("toalha_usada", _middle([_plan.cells_of("W")[1]], 0.8))
	var line: Vector3 = _middle([_plan.cells_of("V")[0]], 1.1)
	_model("toalha_molhada", line)


func _bath(plot: int) -> void:
	var middle: Vector3 = _middle(_plan.gear_of(plot))
	_model("banheira", middle)
	_model("agua", middle + Vector3.UP * 0.74)
	_model("espuma", middle + Vector3.UP * 0.74)
	for puff: Vector3 in [Vector3(-1.0, 1.7, 0.2), Vector3(0.9, 2.0, 0), Vector3(1.25, 1.3, 0.3)]:
		var steam: Node3D = _model("vapor", middle + puff)
		for mesh: MeshInstance3D in steam.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = _steam()
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var guest: Node3D = _person("cliente", middle + Vector3(0.1, 0.12, -0.05), 180, "bathe")
	for robe: Node in guest.find_children("robe*", "Node3D", true, false):
		(robe as Node3D).visible = false


## Tapume em volta do terreno, com a frente aberta no meio, e o material no corredor.
func _work(plot: int) -> void:
	for cell: Vector2i in _plan.porch_of(plot):
		_model("tapume", _middle([cell]) + Vector3(0, 0, CELL / 2.0 - 0.1))
	var middle: Vector3 = _middle(_plan.plot_cells(plot))
	for side: float in [-1.0, 1.0]:
		for step: float in [-0.5, 0.5]:
			var at: Vector3 = middle + Vector3(side * (1.5 * CELL - 0.1), 0, step * CELL)
			_model("tapume", at, 90)
	_model("material", _middle([_plan.front_of(plot)]))
	_model("material", middle + Vector3(-1.2, 0, -0.5), 90)
	_model("caixote", middle + Vector3(1.1, 0, -0.6))


func _people() -> void:
	_cousin = _person("prancheta", _middle([Vector2i(3, 2)]) + Vector3(0.3, 0, 0.1), 150, "hold")
	var towel: Node3D = _model("toalha", _cousin.position + Vector3(0.28, 0.85, 0.5), 150)
	towel.name = "Towel"
	var seats: Array[Vector2i] = _plan.cells_of("R")
	_person("cliente", _middle([seats[1]], 0.02) + Vector3(0, -0.1, 0.1), 180, "sit")
	_person("cliente", _middle([Vector2i(10, 3)]), 100, "walk")


func _person(id: String, at: Vector3, turn: float, pose: String) -> Node3D:
	var who: Node3D = _model(id, at, turn, Models.PEOPLE_LIGHT)
	var player: AnimationPlayer = _play(who, pose)
	player.advance(0.15)
	return who


func _play(who: Node3D, pose: String) -> AnimationPlayer:
	var player: AnimationPlayer = who.find_children("*", "AnimationPlayer", true, false)[0]
	player.play(pose)
	return player


func _columns(cells: Array[Vector2i]) -> Array[int]:
	var columns: Array[int] = []
	for cell: Vector2i in cells:
		if not cell.x in columns:
			columns.append(cell.x)
	return columns


func _middle(cells: Array, height: float = 0.0) -> Vector3:
	return Blocks.at((FloorGrid.middle(cells[0]) + FloorGrid.middle(cells[-1])) / 2.0, height)


func _block(top: Vector3, size: Vector3, over: String, side: String) -> void:
	var block: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	block.mesh = mesh
	block.position = top + Vector3.DOWN * size.y / 2.0
	block.material_override = Models.block_paint(
		load(TEXTURES + over + ".png"), load(TEXTURES + side + ".png")
	)
	_view.world.add_child(block)


## Transparente não escreve profundidade: o vapor fica sem contorno.
func _steam() -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1, 1, 1, 0.55)
	return paint


func _model(
	id: String, at: Vector3, turn: float = 0.0, light: float = Models.SCENERY_LIGHT
) -> Node3D:
	var model: Node3D = Models.spawn(_view.world, load(MODELS + id + ".glb"), light)
	model.position = at
	model.rotation_degrees.y = turn
	return model
