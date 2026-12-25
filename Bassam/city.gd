class_name City

static var cache := {}

static func mat(tex: String, repeat := Vector2.ONE) -> StandardMaterial3D:
	var key := tex + str(repeat)
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/tex/%s.png" % tex)
		m.uv1_scale = Vector3(repeat.x, repeat.y, 1)
		m.roughness = 0.9
		if tex == "leaf":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		cache[key] = m
	return cache[key]

static func mesh(parent: Node, m: Mesh, pos: Vector3, material: Material, far := 220.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = material
	n.position = pos
	n.visibility_range_end = far
	parent.add_child(n)
	return n

static func wall(parent: Node, w: float, h: float, y: float, tex: String, repeat: Vector2) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	for i in 4:
		var a := i * PI / 2
		mesh(parent, q, Vector3(sin(a) * w / 2, y + h / 2, cos(a) * w / 2), mat(tex, repeat), 320.0).rotation.y = a

static func building(parent: Node, at: Vector3, style: String, floors: int) -> void:
	var root := Node3D.new()
	root.position = at
	parent.add_child(root)
	wall(root, 11.0, 3.6, 0.0, "shop", Vector2(3, 1))
	wall(root, 11.0, floors * 3.2, 3.6, style, Vector2(4, floors))
	var top := 3.6 + floors * 3.2
	Util.box(root, Vector3(11.5, 0.5, 11.5), Vector3(0, top, 0), Color("8d7a62"))
	Util.box(root, Vector3(11.4, 0.25, 11.4), Vector3(0, 3.6, 0), Color("7a6a58"))
	var tank := CylinderMesh.new()
	tank.top_radius = 0.9
	tank.bottom_radius = 0.9
	tank.height = 1.6
	mesh(root, tank, Vector3(3, top + 1.1, -3), mat("modern"), 150.0)
	if style != "modern":
		for f in range(1, floors):
			Util.box(root, Vector3(6, 0.15, 0.9), Vector3(0, 3.6 + f * 3.2, 5.9), Color("6e5138"))
			Util.box(root, Vector3(6, 0.08, 0.08), Vector3(0, 4.5 + f * 3.2, 6.3), Color("2b2b2b"))

static func palm(parent: Node, at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = randf() * TAU
	parent.add_child(root)
	var h := randf_range(5.0, 7.5)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.32
	trunk.height = h
	trunk.radial_segments = 10
	mesh(root, trunk, Vector3(0, h / 2, 0), mat("bark", Vector2(3, 6)), 200.0)
	var leaf := QuadMesh.new()
	leaf.size = Vector2(1.9, 1.3)
	leaf.orientation = PlaneMesh.FACE_Y
	for i in 11:
		var arm := Node3D.new()
		arm.position.y = h
		arm.rotation = Vector3(0, i * TAU / 11, 0.55 if i % 2 else 0.2)
		root.add_child(arm)
		var x := 0.0
		var y := 0.0
		for s in 2:
			var bend := -0.1 - s * 0.7
			var part := mesh(arm, leaf, Vector3(x + cos(bend) * 0.9, y + sin(bend) * 0.9, 0), mat("leaf", Vector2(0.5, 1)), 160.0)
			part.rotation.z = bend
			var m2: StandardMaterial3D = mat("leaf", Vector2(0.5, 1)).duplicate() if s else null
			if m2:
				m2.uv1_offset.x = 0.5
				part.material_override = m2
			x += cos(bend) * 1.8
			y += sin(bend) * 1.8
	return root
