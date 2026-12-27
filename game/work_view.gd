class_name WorkView
extends Node3D

## A obra na cena: tapume em volta do terreno, pedreiro dentro e material no corredor.

const CELL: float = FloorGrid.CELL

var _plan: Plan
var _plot: int = -1
var _material: Node3D
var _builder: Body


func _init(plan: Plan) -> void:
	_plan = plan


## `plot` é -1 sem obra. O material só está lá depois que o caminho ficou livre.
func show_work(plot: int, is_up: bool) -> void:
	if plot != _plot:
		_plot = plot
		for piece: Node in get_children():
			piece.queue_free()
		if plot >= 0:
			_build()
	if plot >= 0:
		_material.visible = is_up
		_builder.pose("use" if is_up else "idle")


func _build() -> void:
	var middle: Vector3 = House.middle_of(_plan.plot_cells(_plot))
	var front: Vector3 = House.middle_of([_plan.front_of(_plot)])
	var way: float = signf(front.z - middle.z)
	for cell: Vector2i in _plan.porch_of(_plot):
		var edge: Vector3 = Vector3(0, 0, way * (CELL / 2.0 - 0.1))
		Models.put(self, "tapume", House.middle_of([cell]) + edge)
	for side: float in [-1.0, 1.0]:
		for step: float in [-0.5, 0.5]:
			var at: Vector3 = middle + Vector3(side * (1.5 * CELL - 0.1), 0, step * CELL)
			Models.put(self, "tapume", at, 90)
	Models.put(self, "material", middle + Vector3(-1.2, 0, -0.5), 90)
	Models.put(self, "caixote", middle + Vector3(1.1, 0, -0.6))
	_material = Models.put(self, "material", front)
	_builder = Body.new("pedreiro")
	_builder.position = middle + Vector3(0.1, 0.02, 0.1)
	_builder.look(Vector2(0.8, 0.6))
	add_child(_builder)
