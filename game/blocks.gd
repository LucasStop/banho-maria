class_name Blocks
extends RefCounted

## Do plano das regras para o espaço da cena, e o bloco que marca o alvo.


static func at(plane: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(plane.x, height, plane.y)


static func box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	return node
