class_name FloorGrid
extends RefCounted

## Onde dá para pisar, em casas de 1,5 m. Andar é livre por cima da grade; clientes
## e ajudantes usam o caminho entre casas, sempre em quatro direções. Por isso toda
## passagem tem pelo menos uma casa de largura.

const CELL: float = 1.5

var _paths: AStarGrid2D = AStarGrid2D.new()


func _init(size: Vector2i) -> void:
	_paths.region = Rect2i(Vector2i.ZERO, size)
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_paths.update()
	_paths.fill_solid_region(_paths.region)


static func cell_at(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).floor())


static func middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * CELL


## Distância de um ponto até a beirada de uma casa; zero lá dentro.
static func gap(at: Vector2, cell: Vector2i) -> float:
	var from: Vector2 = Vector2(cell) * CELL
	return at.distance_to(at.clamp(from, from + Vector2(CELL, CELL)))


func open(cell: Vector2i, is_open: bool = true) -> void:
	_paths.set_point_solid(cell, not is_open)


func is_open(cell: Vector2i) -> bool:
	return _paths.is_in_boundsv(cell) and not _paths.is_point_solid(cell)


func has_way(from: Vector2i, to: Vector2i) -> bool:
	return is_open(from) and is_open(to) and not _paths.get_id_path(from, to).is_empty()


## Quantas casas há de uma até a outra, ou -1 sem caminho.
func steps(from: Vector2i, to: Vector2i) -> int:
	if not is_open(from) or not is_open(to):
		return -1
	return _paths.get_id_path(from, to).size() - 1


## Um passo de quem anda sozinho até o meio de uma casa.
func walk(at: Vector2, to: Vector2i, distance: float) -> Vector2:
	if not is_open(cell_at(at)):
		return _step_out(at, distance)
	var path: Array[Vector2i] = _paths.get_id_path(cell_at(at), to)
	if path.is_empty():
		return at
	# Primeiro alinha com a casa atual só no eixo que falta, para não cortar quina.
	var next: Vector2 = middle(path[0])
	if path.size() > 1:
		var along: Vector2 = Vector2(path[1] - path[0])
		var off: Vector2 = (next - at) * Vector2(along.y, along.x).abs()
		next = at + off if off.length() > 0.02 else middle(path[1])
	return at.move_toward(next, distance)


## Move um corpo quadrado de meia largura `half` e para na parede, um eixo por vez.
## Quem ficou onde fechou, numa sala demolida, sai para a casa livre ao lado.
func slide(at: Vector2, by: Vector2, half: float) -> Vector2:
	if not _fits(at, half):
		return _step_out(at, by.length())
	var to: Vector2 = Vector2(at.x + by.x, at.y)
	if not _fits(to, half):
		to.x = at.x
	to.y = at.y + by.y
	if not _fits(to, half):
		to.y = at.y
	return to


## A casa aberta mais perto, a pé, entre as que `accepts` aceita.
func nearest(from: Vector2i, accepts: Callable) -> Vector2i:
	var seen: Dictionary[Vector2i, bool] = {from: true}
	var line: Array[Vector2i] = [from]
	while not line.is_empty():
		var cell: Vector2i = line.pop_front()
		if is_open(cell) and accepts.call(cell):
			return cell
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if is_open(cell + side) and not seen.has(cell + side):
				seen[cell + side] = true
				line.append(cell + side)
	return Vector2i(-1, -1)


func _step_out(at: Vector2, distance: float) -> Vector2:
	var free: Vector2i = nearest(cell_at(at), func(_cell: Vector2i) -> bool: return true)
	return at if free.x < 0 else at.move_toward(middle(free), distance)


func _fits(at: Vector2, half: float) -> bool:
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		if not is_open(cell_at(at + corner * half)):
			return false
	return true
