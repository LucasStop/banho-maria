class_name Blocks
extends RefCounted

## Blocos e textos do protótipo cinza, sem arte.


static func at(plane: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(plane.x, height, plane.y)


static func box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return paint(mesh, color)


static func paint(mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	return node


static func tint(node: MeshInstance3D, color: Color) -> void:
	((node.mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color = color
