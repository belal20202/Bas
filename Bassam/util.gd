class_name Util

static func box(parent: Node, size: Vector3, pos: Vector3, color: Color, solid := false) -> Node3D:
	var mesh = MeshInstance3D.new()
	var b = BoxMesh.new()
	b.size = size
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	b.material = m
	mesh.mesh = b
	var node: Node3D = mesh
	if solid:
		node = StaticBody3D.new()
		node.add_child(mesh)
		collider(node, size, Vector3.ZERO)
	node.position = pos
	parent.add_child(node)
	return node

static var surf_mats := {}

static func surface(parent: Node, size: Vector2, pos: Vector3, tex: String, repeat := Vector2.ONE, turn := 0.0, tint := Color.WHITE) -> void:
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = size
	var key := tex + str(repeat) + str(tint)
	if not surf_mats.has(key):
		var nm := StandardMaterial3D.new()
		nm.albedo_texture = load("res://assets/roads/%s.png" % tex)
		nm.albedo_color = tint
		nm.uv1_scale = Vector3(repeat.x, repeat.y, 1)
		nm.roughness = 0.95
		surf_mats[key] = nm
	var m: StandardMaterial3D = surf_mats[key]
	plane.material = m
	mesh.mesh = plane
	mesh.position = pos
	mesh.rotation.y = turn
	parent.add_child(mesh)

static func collider(body: Node, size: Vector3, pos: Vector3) -> void:
	var c = CollisionShape3D.new()
	var s = BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = pos
	body.add_child(c)

static func model(parent: Node, name: String, pos: Vector3, s: float, turn := 0.0) -> Node3D:
	var n: Node3D = load("res://assets/city/%s.gltf" % name).instantiate()
	n.position = pos
	n.scale = Vector3.ONE * s
	n.rotation.y = turn
	parent.add_child(n)
	for mesh in n.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 170.0
	return n

static func person(parent: Node, who := "") -> AnimationPlayer:
	var id: String = who if who else ["Male_Adult_02", "Male_Adult_03", "Male_Adult_08", "Male_Adult_09", "Male_Adult_10", "Male_Adult_15", "Male_Adult_17", "Male_Adult_19", "Male_Adult_20", "Female_Adult_05", "Female_Adult_06", "Female_Adult_07"].pick_random()
	var n: Node3D = load("res://assets/humans/%s/Export/%s.fbx" % [id, id]).instantiate()
	n.rotation.y = PI
	parent.add_child(n)
	for mesh in n.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 90.0
	var skel: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var lib := AnimationLibrary.new()
	var sex := "m" if id.begins_with("Male") else "f"
	for pair in [["Idle", "idle_neutral_01"], ["Walk", "walk_neutral"], ["Run", "run_neutral"]]:
		var src: Node = load("res://assets/humans/anim/%s_%s.max.fbx" % [sex, pair[1]]).instantiate()
		var ap: AnimationPlayer = src.find_children("*", "AnimationPlayer", true, false)[0]
		var a: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate(true)
		a.loop_mode = Animation.LOOP_LINEAR
		for t in range(a.get_track_count() - 1, -1, -1):
			var path := a.track_get_path(t)
			var bone := str(path.get_concatenated_subnames())
			if skel.find_bone(bone) < 0:
				a.remove_track(t)
			elif bone == "Bip01" and a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				var first: Vector3 = a.track_get_key_value(t, 0)
				var last: Vector3 = a.track_get_key_value(t, a.track_get_key_count(t) - 1)
				parent.set_meta(pair[0], Vector2(last.x - first.x, last.z - first.z).length() / a.length)
				for k in a.track_get_key_count(t):
					var v: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))
		lib.add_animation(pair[0], a)
		src.free()
	var anim := AnimationPlayer.new()
	n.add_child(anim)
	anim.root_node = anim.get_path_to(skel.get_parent())
	anim.add_animation_library("", lib)
	anim.play("Idle")
	return anim
