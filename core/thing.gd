class_name Thing
extends Packed

## Um objeto numerado, com um dono por vez: o chão, uma mão, um posto ou uma sala.
## Nada é criado nem some durante o dia: os sais, o balde, a lenha e a lama voltam a ser usados.

enum Kind { TOWEL, SALTS, MOP, WOOD, BUCKET, ROSEMARY, LAVENDER, MUD }
## Só para toalha. Seca é o mesmo que limpa.
enum State { CLEAN, USED, WASHED }
## `CLIENT` é a toalha que o economista leva; `AWAY`, a que já saiu e volta amanhã.
enum Place { FLOOR, HAND, STATION, ROOM, CLIENT, AWAY }

var id: int = 0
var kind: int = Kind.TOWEL
var state: int = State.CLEAN
var place: int = Place.FLOOR
## Número da pessoa, do posto, da sala ou do cliente; 0 no chão.
var holder: int = 0
## Só vale no chão.
var pos: Vector2 = Vector2.ZERO
## Segundos que faltam para lavar ou secar.
var wait: float = 0.0


func _init(in_id: int = 0, in_kind: int = Kind.TOWEL) -> void:
	id = in_id
	kind = in_kind


func fields() -> PackedStringArray:
	return ["id", "kind", "state", "place", "holder", "pos", "wait"]


func is_in(in_place: Place, in_holder: int) -> bool:
	return place == in_place and holder == in_holder


func give(in_place: Place, in_holder: int) -> void:
	place = in_place
	holder = in_holder
	pos = Vector2.ZERO
	wait = 0.0


func drop(at: Vector2) -> void:
	give(Place.FLOOR, 0)
	pos = at


func is_towel(in_state: State) -> bool:
	return kind == Kind.TOWEL and state == in_state


## Está onde alguém pode ir buscar.
func is_loose() -> bool:
	return place == Place.FLOOR or place == Place.STATION or place == Place.ROOM


func is_heavy() -> bool:
	return kind == Kind.WOOD or kind == Kind.BUCKET


## Número do objeto, ou 0 se não houver.
static func number_of(thing: Thing) -> int:
	return thing.id if thing != null else 0
