class_name Station
extends RefCounted

## Lugar fixo da planta que guarda objetos. Não tem estado: o dono fica no objeto.

enum Kind { WASHER, LINE, SHELF, COUNTER, WOODPILE, WELL, CLAY }

const LETTERS: Dictionary[String, Kind] = {
	"W": Kind.WASHER,
	"V": Kind.LINE,
	"H": Kind.SHELF,
	"L": Kind.WOODPILE,
	"B": Kind.WELL,
	"M": Kind.CLAY
}

var kind: Kind
var cells: Array[Vector2i]


func _init(in_kind: Kind, in_cells: Array[Vector2i]) -> void:
	kind = in_kind
	cells = in_cells


## Cada casa de balcão é um posto; as outras letras formam um posto só.
static func all_in(plan: Plan) -> Array[Station]:
	var stations: Array[Station] = []
	for letter: String in LETTERS:
		stations.append(Station.new(LETTERS[letter], plan.cells_of(letter)))
	for cell: Vector2i in plan.cells_of("C"):
		stations.append(Station.new(Kind.COUNTER, [cell]))
	return stations


func room_for(balance: Balance) -> int:
	match kind:
		Kind.WASHER:
			return balance.washer_size
		Kind.LINE:
			return balance.line_size
		Kind.SHELF, Kind.WOODPILE, Kind.CLAY:
			return 99
	return 1


func takes(thing: Thing) -> bool:
	match kind:
		Kind.WASHER:
			return thing.is_towel(Thing.State.USED)
		Kind.LINE:
			return thing.is_towel(Thing.State.WASHED)
		Kind.SHELF:
			return thing.is_towel(Thing.State.CLEAN)
		Kind.WOODPILE:
			return thing.kind == Thing.Kind.WOOD
		Kind.WELL:
			return thing.kind == Thing.Kind.BUCKET
		Kind.CLAY:
			return thing.kind == Thing.Kind.MUD
	return true


func time_for(balance: Balance) -> float:
	match kind:
		Kind.WASHER:
			return balance.wash_seconds
		Kind.LINE:
			return balance.dry_seconds
	return 0.0


func finish(thing: Thing) -> void:
	thing.state = Thing.State.WASHED if kind == Kind.WASHER else Thing.State.CLEAN
