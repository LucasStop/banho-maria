extends Node

## Todas as pessoas do jogo lado a lado, na luz e na câmera do jogo. Cena solta, sem
## regra. Com `-- PASTA` grava parado, no banho (sem roupão) e carregando, e sai.

const PEOPLE: Array[String] = [
	"prancheta",
	"bermuda",
	"galocha",
	"gravata",
	"ajudante",
	"pedreiro",
	"cliente",
	"seresteiro",
	"apressada",
	"friorento",
	"indecisa",
	"economista",
	"dorminhoco"
]
const COLUMNS: int = 7
const GAP: Vector2 = Vector2(2.2, 2.6)

var _view: PixelView = PixelView.new()
var _players: Array[AnimationPlayer] = []


func _ready() -> void:
	add_child(_view)
	# A segunda fileira mostra as costas.
	for index: int in PEOPLE.size():
		for back: int in 2:
			_stand(PEOPLE[index], index, back)
	_view.look_at_point(Vector3((COLUMNS - 1) * GAP.x / 2.0, 0.5, GAP.y * 1.5))
	var folder: String = "".join(OS.get_cmdline_user_args())
	if folder == "":
		return
	for pose: String in ["idle", "carry", "bathe"]:
		for robe: Node in find_children("robe*", "Node3D", true, false):
			(robe as Node3D).visible = pose != "bathe"
		for player: AnimationPlayer in _players:
			player.play(pose)
			player.advance(0.15)
			player.pause()
		for frame: int in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, pose])
	get_tree().quit()


func _stand(id: String, index: int, back: int) -> void:
	var scene: PackedScene = load("res://assets/models/%s.glb" % id)
	var who: Node3D = Models.spawn(_view.world, scene, Models.PEOPLE_LIGHT)
	var row: int = floori(index / float(COLUMNS)) * 2 + back
	who.position = Vector3(index % COLUMNS * GAP.x, 0, row * GAP.y)
	who.rotation_degrees.y = 0 if back == 1 else 180
	var player: AnimationPlayer = who.find_children("*", "AnimationPlayer", true, false)[0]
	player.play("idle")
	_players.append(player)
