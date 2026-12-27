class_name House
extends Node3D

## A maquete parada: chão, paredes, balcões e recepção, montados a partir da planta.
## Os terrenos trocam de piso quando viram sala.

const TEXTURES: String = "res://assets/textures/"
const CELL: float = FloorGrid.CELL
const WALL: float = 0.3
const STATIONS: Dictionary[String, String] = {
	"W": "tanque",
	"V": "varal",
	"H": "prateleira",
	"C": "balcao",
	"L": "pilha",
	"B": "bica",
	"M": "tina"
}

var plan: Plan

var _plots: Array[MeshInstance3D] = []


func _init(in_plan: Plan) -> void:
	plan = in_plan
	_add_floor()
	_add_walls()
	_add_stations()
	for plot: int in Spa.PLOTS:
		var size: Vector3 = Vector3(3 * CELL, 0.1, 2 * CELL)
		_plots.append(_block(middle_of(plan.plot_cells(plot), 0.02), size, "terreno", "terreno"))


## O meio de um grupo de casas em retângulo.
static func middle_of(cells: Array, height: float = 0.0) -> Vector3:
	return Blocks.at((FloorGrid.middle(cells[0]) + FloorGrid.middle(cells[-1])) / 2.0, height)


## Azulejo nos terrenos com sala, terra nos outros.
func lay(rooms: Array[Room]) -> void:
	for plot: int in Spa.PLOTS:
		var is_room: bool = rooms.any(func(room: Room) -> bool: return room.plot == plot)
		var skin: Texture2D = _texture("azulejo_sala" if is_room else "terreno")
		var paint: ShaderMaterial = _plots[plot].material_override
		paint.set_shader_parameter("albedo_texture", skin)
		paint.set_shader_parameter("side_texture", skin)


## O tamanho de dentro: a última coluna é a parede com a porta.
func _inside() -> Vector2:
	return Vector2(plan.size() - Vector2i.RIGHT) * CELL


func _add_floor() -> void:
	var size: Vector2 = _inside()
	_block(Blocks.at(size / 2.0, -0.12), Vector3(60, 1, 40), "grama", "grama")
	_block(Blocks.at(size / 2.0), Vector3(size.x, 0.4, size.y), "azulejo", "borda")
	var path: Vector3 = middle_of([plan.cells_of("D")[0]], -0.02) + Vector3(2, 0, 0)
	_block(path, Vector3(5.5, 0.3, CELL), "azulejo", "borda")
	for letter: String in ["B", "M"]:
		var niche: Vector3 = middle_of([plan.cells_of(letter)[0]], -0.01)
		_block(niche, Vector3(CELL, 0.3, CELL), "azulejo", "borda")


## Casinha sem telhado: parede alta atrás, mureta nos lados e na frente.
func _add_walls() -> void:
	var size: Vector2 = _inside()
	var wide: float = size.x + 2.0 * WALL
	var right: float = size.x + WALL / 2.0
	_wall(Vector3(size.x / 2.0, 1.7, -WALL / 2.0), Vector3(wide, 1.9, WALL))
	_wall(Vector3(size.x / 2.0, 0.35, size.y + WALL / 2.0), Vector3(wide, 0.55, WALL))
	_wall(Vector3(-WALL / 2.0, 0.6, size.y / 2.0), Vector3(WALL, 0.8, size.y))
	# À direita a parede abre na porta e nos nichos da bica e da tina de lama.
	var start: int = 0
	for y: int in plan.size().y + 1:
		if y < plan.size().y and plan.rows[y][-1] == "#":
			continue
		if y > start:
			var long: float = (y - start) * CELL
			_wall(Vector3(right, 0.6, start * CELL + long / 2.0), Vector3(WALL, 0.8, long))
		start = y + 1
	var door: Vector3 = middle_of([plan.cells_of("D")[0]])
	Models.put(self, "placa", Vector3(size.x + 1.4, 0, door.z + CELL / 2.0 + 0.6))
	Models.put(self, "planta", Vector3(size.x + 1.0, 0, door.z - 2.0 * CELL))


func _add_stations() -> void:
	for letter: String in STATIONS:
		var columns: Dictionary[int, Array] = {}
		for cell: Vector2i in plan.cells_of(letter):
			columns.get_or_add(cell.x, []).append(cell)
		for column: int in columns:
			Models.put(self, STATIONS[letter], middle_of(columns[column]))
	for cell: Vector2i in plan.cells_of("R"):
		Models.put(self, "banco", middle_of([cell]))


func _wall(top: Vector3, size: Vector3) -> void:
	_block(top, size, "borda", "parede")


func _block(top: Vector3, size: Vector3, over: String, side: String) -> MeshInstance3D:
	var block: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	block.mesh = mesh
	block.position = top + Vector3.DOWN * size.y / 2.0
	block.material_override = Models.block_paint(_texture(over), _texture(side))
	add_child(block)
	return block


func _texture(id: String) -> Texture2D:
	return load(TEXTURES + id + ".png")
