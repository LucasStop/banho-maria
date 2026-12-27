class_name Balance
extends Resource

## Números do jogo (GDD, seção 4). Os valores moram em `data/balance.tres`.

@export_group("Pessoa")
@export var walk_speed: float
## Com balde ou lenha na mão.
@export var loaded_speed: float
## Aceleração no chão seco e no molhado, que escorrega.
@export var grip: float
@export var wet_grip: float
@export var dash_speed: float
@export var dash_seconds: float
@export var dash_rest: float
## Alcance até a beirada de um lugar fixo e até o meio de um objeto ou colega.
@export var reach: float
@export var hand_reach: float

@export_group("Salas")
## Quanto dura o serviço, na ordem de `Room.Kind`.
@export var service_seconds: PackedFloat32Array
## Varrer a cinza, trocar o lençol ou lavar a bacia.
@export var tidy_seconds: float

@export_group("Banheira")
@export var fill_seconds: float
@export var drain_seconds: float
## Depois de cheia, quanto espera para molhar a primeira casa e cada uma das outras.
@export var spill_grace: float
@export var spill_every: float
@export var spill_cells: int
@export var mop_seconds: float

@export_group("Sauna")
## Quantas pessoas levam lenha ao mesmo tempo.
@export var logs: int
## Fogo que uma lenha dá e o máximo que a sauna guarda.
@export var wood_seconds: float
@export var fire_most: float

@export_group("Lama")
## Quantas pessoas levam lama ao mesmo tempo.
@export var clays: int
@export var mix_seconds: float
@export var spread_seconds: float

@export_group("Toalha")
@export var towels: int
@export var towels_per_room: int
@export var wash_seconds: float
@export var dry_seconds: float
@export var washer_size: int
@export var line_size: int

@export_group("Cliente")
@export var client_speed: float
## Do fácil ao difícil.
@export var level_patience: PackedFloat32Array
## Parte da paciência que volta quando a pessoa é atendida.
@export var relief: float
@export var tip: float
## Na ordem de `Room.Kind`.
@export var prices: PackedInt32Array

@export_group("Mania")
## Primeiro dia com manias e, em `Client.Habit`, a de cada cliente, em roda.
@export var habits_from: int
@export var habits: PackedInt32Array
## Do seresteiro: até onde a música chega e quanto a paciência gasta lá.
@export var song_reach: float
@export var song_calm: float
## Da apressada: quanto da paciência ela tem e quantas vezes a gorjeta.
@export var hasty_patience: float
@export var hasty_tip: float
## Quanto a indecisa pensa e quanto o economista disfarça na porta.
@export var doubt_seconds: float
@export var door_seconds: float

@export_group("Ajudante")
@export var hire_price: int
@export var helper_speed: float
## Parado com algo na mão por este tempo, larga.
@export var helper_hold: float

@export_group("Apontar")
## Quanto o lugar fica marcado, de quanto em quanto tempo dá para apontar e, sem
## mouse, a que distância à frente.
@export var ping_seconds: float
@export var ping_every: float
@export var ping_distance: float

@export_group("Obra")
## Na ordem de `Room.Kind`.
@export var build_prices: PackedInt32Array
## Segundos de spa aberto.
@export var build_seconds: float

@export_group("Dívida")
## Cada parcela e o primeiro dia antes do qual ela pode ser paga.
@export var debts: PackedInt32Array
@export var debt_days: PackedInt32Array

@export_group("Dia")
@export var minutes: PackedFloat32Array
@export var clients: PackedInt32Array
## Serviços por cliente, em média.
@export var services: PackedFloat32Array
## Na ordem de 1 a 4 pessoas.
@export var crowd: PackedFloat32Array
## Quantos chegam, do fácil ao difícil.
@export var level_clients: PackedFloat32Array
## A primeira pessoa entra neste segundo e a última, este tanto antes de fechar.
@export var first_arrival: float
@export var last_arrival: float
## Depois de fechar a porta, tempo para atender quem está dentro.
@export var overtime: float


func clients_on(day: int, people: int, level: int) -> int:
	var many: float = crowd[clampi(people, 1, crowd.size()) - 1] * level_clients[level]
	return roundi(clients[_index(day)] * many)


func seconds_on(day: int) -> float:
	return minutes[_index(day)] * 60.0


func services_on(day: int) -> float:
	return services[_index(day)]


## Depois do dia 10, todo dia é como o dia 10.
func _index(day: int) -> int:
	return clampi(day, 1, clients.size()) - 1
