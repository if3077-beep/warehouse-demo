extends RefCounted

# Each face wraps around the same inset box so the corner normals meet across seams.
static func mesh(size: Vector3, radius: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5
	var inset := half - Vector3.ONE * radius
	var vertex_start := 0

	for face: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		var u := Vector3.FORWARD if absf(face.x) > 0.5 else Vector3.RIGHT
		var v := face.cross(u)
		var half_u := half.dot(u.abs())
		var half_v := half.dot(v.abs())
		var face_center := face * half.dot(face.abs())
		var horizontal := _samples(half_u, radius)
		var vertical := _samples(half_v, radius)
		var stride := horizontal.size()

		for y: float in vertical:
			for x: float in horizontal:
				var point := face_center + u * x + v * y
				var core := point.clamp(-inset, inset)
				var normal := (point - core).normalized()
				surface.set_normal(normal)
				surface.set_uv(Vector2(x / half_u, y / half_v) * 0.5 + Vector2(0.5, 0.5))
				surface.add_vertex(core + normal * radius)

		for row in range(vertical.size() - 1):
			for column in range(stride - 1):
				var a := vertex_start + row * stride + column
				surface.add_index(a)
				surface.add_index(a + stride)
				surface.add_index(a + 1)
				surface.add_index(a + 1)
				surface.add_index(a + stride)
				surface.add_index(a + stride + 1)
		vertex_start += stride * vertical.size()

	surface.generate_tangents()
	return surface.commit()


static func _samples(half: float, radius: float) -> PackedFloat32Array:
	return PackedFloat32Array([
		-half, -half + radius * 0.43, -half + radius,
		half - radius, half - radius * 0.43, half,
	])
