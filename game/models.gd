class_name Models
extends RefCounted

## Põe modelo ou bloco em cena com a luz do jogo (`toon.gdshader`).

const FOLDER: String = "res://assets/models/"
const TOON: Shader = preload("res://game/shaders/toon.gdshader")
## As pessoas recebem mais luz ambiente, para o rosto não sumir.
const PEOPLE_LIGHT: float = 0.85
const SCENERY_LIGHT: float = 0.6


static func spawn(parent: Node, scene: PackedScene, ambient: float = SCENERY_LIGHT) -> Node3D:
	var model: Node3D = scene.instantiate()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = mesh.mesh.surface_get_material(0)
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = TOON
		paint.set_shader_parameter("albedo_texture", source.albedo_texture)
		paint.set_shader_parameter("ambient_energy", ambient)
		mesh.material_override = paint
	parent.add_child(model)
	return model


static func scene(id: String) -> PackedScene:
	return load(FOLDER + id + ".glb")


static func put(
	parent: Node, id: String, at: Vector3, turn: float = 0.0, ambient: float = SCENERY_LIGHT
) -> Node3D:
	var model: Node3D = spawn(parent, scene(id), ambient)
	model.position = at
	model.rotation_degrees.y = turn
	return model


## Transparente não escreve profundidade: o vapor fica sem contorno.
static func make_steam(model: Node3D) -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1, 1, 1, 0.55)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = paint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Textura que se repete pelo tamanho do bloco: `top` em cima, `side` nos lados.
static func block_paint(top: Texture2D, side: Texture2D) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = TOON
	paint.set_shader_parameter("tiled", true)
	paint.set_shader_parameter("albedo_texture", top)
	paint.set_shader_parameter("side_texture", side)
	return paint


static func flat_paint(color: Color) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = TOON
	paint.set_shader_parameter("color", color)
	return paint
