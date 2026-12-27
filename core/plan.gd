class_name Plan
extends Resource

## A planta: um corredor em anel, com 6 terrenos por fora e os balcões no meio.
## Cada letra é uma casa: 1 a 6 terreno, W tanque, V varal, H prateleira, C balcão,
## L pilha de lenha, B bica do balde, M tina de lama, R recepção, D porta, `.` corredor e
## `#` parede.

@export var rows: PackedStringArray
## Onde cada ajudante espera, na ordem de `Helper.Task`. Nunca em frente a um terreno.
@export var homes: Array[Vector2i]


func size() -> Vector2i:
	return Vector2i(rows[0].length(), rows.size())


func cells_of(letter: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in rows.size():
		for x: int in rows[y].length():
			if rows[y][x] == letter:
				cells.append(Vector2i(x, y))
	return cells


func plot_cells(plot: int) -> Array[Vector2i]:
	return cells_of(str(plot + 1))


## A fileira do terreno encostada no corredor, por onde se entra na sala.
func porch_of(plot: int) -> Array[Vector2i]:
	return plot_cells(plot).filter(
		func(cell: Vector2i) -> bool: return _is_corridor(cell + _outward(plot))
	)


## A casa do corredor em frente ao meio do terreno: é onde fica o material da obra.
func front_of(plot: int) -> Vector2i:
	return porch_of(plot)[1] + _outward(plot)


## Banheira, forno ou maca: a fileira do fundo.
func gear_of(plot: int) -> Array[Vector2i]:
	var porch: Array[Vector2i] = porch_of(plot)
	return plot_cells(plot).filter(func(cell: Vector2i) -> bool: return not cell in porch)


func _outward(plot: int) -> Vector2i:
	return Vector2i.DOWN if plot_cells(plot)[0].y == 0 else Vector2i.UP


func _is_corridor(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size()).has_point(cell) and rows[cell.y][cell.x] == "."
