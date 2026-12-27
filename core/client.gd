class_name Client
extends Packed

## Quem veio tomar banho. Espera na recepção e na sala; a paciência só gasta aí.

enum Phase { ARRIVING, WAITING, GOING, BATHING, WANTS_TOWEL, LEAVING }

var id: int = 0
var phase: int = Phase.ARRIVING
var pos: Vector2 = Vector2.ZERO
## Serviços que faltam, na ordem, em `Room.Kind`.
var wants: Array[int] = []
var patience: float = 0.0
## Com quanta chegou: depende da dificuldade do dia.
var patience_most: float = 1.0
## Segundos que faltam na sala.
var wait: float = 0.0
## Índice da sala, ou -1.
var room: int = -1
var is_angry: bool = false


func _init(in_id: int = 0) -> void:
	id = in_id


func fields() -> PackedStringArray:
	return ["id", "phase", "pos", "wants", "patience", "patience_most", "wait", "room", "is_angry"]


func is_waiting() -> bool:
	return phase == Phase.WAITING or phase == Phase.WANTS_TOWEL
