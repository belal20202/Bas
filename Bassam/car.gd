class_name Car
extends CharacterBody3D

const SPECS := {
	"hatch": {"file": "CarConcept", "paint": ["Paint"], "glass": ["Glass"], "hide": ["Interior", "Engine"], "wheels": ["WheelFrontL", "WheelFrontR", "WheelRearL", "WheelRearR"], "radius": 0.34},
	"ferrari": {"file": "ferrari", "paint": ["Body_Color"], "glass": ["Glass_Gray"], "hide": [], "wheels": ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"], "radius": 0.33},
	"truck": {"file": "milktruck", "paint": [], "glass": [], "hide": [], "wheels": [], "radius": 0.4},
}
const COLORS := [Color("f2f2f0"), Color("b9bdc2"), Color("17181a"), Color("1c3a6b"), Color("7a1a1f"), Color("c9b48a"), Color("3d4a3e")]
static var mats := {}

var active := false
var ai := false
var speed := 0.0
var steer := 0.0
var kind := "hatch"
var color := Color.WHITE
var night := false:
	set(v):
		night = v
		if lights:
			lights.visible = v
var model: Node3D
var wheels := []
var rest := []
var axes := []
var pbs := []
var spin := 0.0
var lights: Node3D
var tilt := 0.0
var dir := Vector3.FORWARD
var last_cross := Vector2(1e9, 1e9)
var stuck := 0.0
signal crashed(impact: float, other)
var health := 100.0
var fuel := 100.0
var police := false
var pursue: Node3D
var ai_speed := 9.0
var eye := 1.1
var eye_z := -0.1
var crash_cd := 0.0
var smoke: CPUParticles3D
var bar_mats := []

func _ready() -> void:
	add_to_group("vehicle")
	var spec: Dictionary = SPECS[kind]
	model = load("res://assets/cars/%s.glb" % spec.file).instantiate()
	model.rotation.y = PI
	add_child(model)
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		mesh.visibility_range_end = 220.0
		for h in spec.hide:
			if h in str(mesh.name):
				mesh.visible = false
		for i in mesh.mesh.get_surface_count():
			var m: Material = mesh.mesh.surface_get_material(i)
			var nm := m.resource_name if m else ""
			for p in spec.paint:
				if p in nm:
					mesh.set_surface_override_material(i, tinted(m, nm, color))
			for g in spec.glass:
				if g in nm:
					mesh.set_surface_override_material(i, glass(m, nm))
	var low := 1e9
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		if not mesh.visible:
			continue
		var b: AABB = (model.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	low = box.position.y
	var grounded: Vector3 = model.position
	model.position.y = -low * 1.0 + 0.02
	for n in spec.wheels:
		var w: Node3D = model.find_child(n, true, false)
		if w:
			var pb: Basis = (model.global_transform.affine_inverse() * w.get_parent().global_transform).basis
			wheels.append(w)
			rest.append(w.transform.basis)
			pbs.append(pb)
			axes.append(((pb * w.transform.basis).inverse() * Vector3.RIGHT).normalized())
	var len := box.size.z
	var wid := box.size.x
	var hgt := box.size.y
	Util.collider(self, Vector3(wid * 0.95, hgt * 0.8, len * 0.95), Vector3(0, hgt * 0.45, 0))
	eye = hgt * 1.02
	eye_z = -len * 0.07
	smoke = CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.25, 0.25, 0.25, 0.55)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = smat
	smoke.mesh = sm
	smoke.amount = 20
	smoke.lifetime = 1.6
	smoke.direction = Vector3.UP
	smoke.spread = 20.0
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.gravity = Vector3(0, 1.0, 0)
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.6
	smoke.position = Vector3(0, hgt * 0.7, -len * 0.3)
	smoke.emitting = false
	add_child(smoke)
	if police:
		for k in 2:
			var bar := Util.box(self, Vector3(0.45, 0.14, 0.25), Vector3(-0.3 + k * 0.6, hgt + 0.1, -0.1), Color.RED if k == 0 else Color(0.1, 0.3, 1.0))
			var bm: StandardMaterial3D = bar.mesh.material
			bm.emission_enabled = true
			bm.emission = bm.albedo_color
			bar_mats.append(bm)
	lights = Node3D.new()
	lights.visible = night
	add_child(lights)
	for x in [-1.0, 1.0]:
		var s := SpotLight3D.new()
		s.position = Vector3(x * wid * 0.32, hgt * 0.4, -len * 0.5)
		s.spot_range = 30.0
		s.spot_angle = 36.0
		s.light_energy = 3.0
		lights.add_child(s)

static func tinted(m: Material, nm: String, c: Color) -> Material:
	var key := nm + str(c)
	if not mats.has(key):
		var d: StandardMaterial3D = m.duplicate()
		d.albedo_color = c
		d.metallic = 0.55
		d.roughness = 0.25
		d.clearcoat_enabled = true
		d.clearcoat = 1.0
		d.clearcoat_roughness = 0.05
		mats[key] = d
	return mats[key]

static func glass(m: Material, nm: String) -> Material:
	if not mats.has("g" + nm):
		var d: StandardMaterial3D = m.duplicate()
		d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		d.albedo_color = Color(0.04, 0.06, 0.08, 0.62)
		d.roughness = 0.04
		d.metallic = 0.4
		mats["g" + nm] = d
	return mats["g" + nm]

func place_near(center: Vector3) -> void:
	var d: float = [1.0, -1.0].pick_random()
	var x_axis := randf() < 0.5
	dir = Vector3(d, 0, 0) if x_axis else Vector3(0, 0, d)
	var line := roundf(randf_range(-4, 4) + (center.z if x_axis else center.x) / 30.0) * 30.0
	var along := (center.x if x_axis else center.z) + randf_range(-170, 170)
	var right := Vector3(-dir.z, 0, dir.x)
	var p := Vector3(along, 0, line) if x_axis else Vector3(line, 0, along)
	p += right * 2.5
	p = p.clamp(Vector3(-1880, 0, -1880), Vector3(1880, 0, 1880))
	if p.x > 40 and p.x < 140 and p.z > 40 and p.z < 140:
		p.x = -p.x
	position = p
	rotation.y = atan2(-dir.x, -dir.z)
	speed = 0.0

func place_at(p: Vector3, d: Vector3) -> void:
	dir = d
	var right := Vector3(-dir.z, 0, dir.x)
	position = p + right * 2.5
	rotation.y = atan2(-dir.x, -dir.z)
	speed = 0.0

func drive_police(delta: float) -> void:
	if pursue == null or not is_instance_valid(pursue):
		speed = move_toward(speed, 0.0, 10.0 * delta)
		return
	var to := pursue.position - position
	to.y = 0.0
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 2.4 * delta)
	speed = move_toward(speed, 0.0 if to.length() < 5.5 else ai_speed, 12.0 * delta)
	if absf(speed) > 4.0 and get_real_velocity().length() < 1.0:
		stuck += delta
	else:
		stuck = 0.0
	if stuck > 1.0:
		rotation.y += PI * 0.6
		stuck = 0.0

func drive_ai(delta: float) -> void:
	var right := Vector3(-dir.z, 0, dir.x)
	var blocked := false
	for o in get_tree().get_nodes_in_group("vehicle") + get_tree().get_nodes_in_group("npc"):
		if o == self:
			continue
		var rel: Vector3 = o.position - position
		var ahead := rel.dot(dir)
		if ahead > 0.0 and ahead < 10.0 and absf(rel.dot(right)) < 2.4:
			blocked = true
			break
	speed = move_toward(speed, 0.0 if blocked else ai_speed, (22.0 if blocked else 5.0) * delta)
	var coord := position.x if absf(dir.x) > 0.5 else position.z
	var nearest := roundf(coord / 30.0) * 30.0
	var cross := Vector2(roundf(position.x / 30.0), roundf(position.z / 30.0))
	if absf(coord - nearest) < 1.2 and cross != last_cross:
		last_cross = cross
		var r := randf()
		if r < 0.28:
			dir = dir.rotated(Vector3.UP, PI / 2).round()
		elif r < 0.56:
			dir = dir.rotated(Vector3.UP, -PI / 2).round()
	var ahead_p := position + dir * 16.0
	if (ahead_p.x > 55 and ahead_p.x < 125 and ahead_p.z > 55 and ahead_p.z < 125) or absf(ahead_p.x) > 1930 or absf(ahead_p.z) > 1930:
		dir = dir.rotated(Vector3.UP, PI / 2).round()
	right = Vector3(-dir.z, 0, dir.x)
	if absf(dir.x) > 0.5:
		var target := roundf(position.z / 30.0) * 30.0 + right.z * 2.5
		position.z += (target - position.z) * minf(1.0, 2.5 * delta)
	else:
		var target := roundf(position.x / 30.0) * 30.0 + right.x * 2.5
		position.x += (target - position.x) * minf(1.0, 2.5 * delta)
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), 4.0 * delta)

func _physics_process(delta: float) -> void:
	var before := speed
	crash_cd = maxf(0.0, crash_cd - delta)
	if police:
		drive_police(delta)
	elif ai:
		drive_ai(delta)
	else:
		var gas = Input.get_axis("down", "up") if active else 0.0
		var top := 30.0 if kind == "ferrari" else (16.0 if kind == "truck" else 21.0)
		if health <= 0.0:
			top = 0.0
		elif fuel <= 0.0:
			top = 3.0
		if active and absf(speed) > 0.5:
			fuel = maxf(0.0, fuel - absf(speed) * delta * 0.012)
		speed = move_toward(speed, gas * (top if gas > 0 else 8.0), (30.0 if gas * speed < 0 else (14.0 if kind == "ferrari" else 9.0)) * delta)
		if active:
			steer = move_toward(steer, Input.get_axis("right", "left"), 4.5 * delta)
		else:
			steer = move_toward(steer, 0.0, 5.0 * delta)
			speed = move_toward(speed, 0.0, 6.0 * delta)
		rotation.y += steer * delta * clampf(speed / 5.0, -1.0, 1.0) * (2.1 - absf(speed) / 24.0)
	velocity = -transform.basis.z * speed
	move_and_slide()
	if get_slide_collision_count() > 0:
		var other = get_slide_collision(0).get_collider()
		speed *= 0.85
		if absf(before) > 7.0 and crash_cd <= 0.0:
			crash_cd = 0.6
			health = maxf(0.0, health - (absf(before) - 6.0) * 1.3)
			crashed.emit(absf(before), other)
	smoke.emitting = health < 45.0
	if police and bar_mats.size() == 2:
		var f := int(Time.get_ticks_msec() / 180) % 2
		bar_mats[0].emission_energy_multiplier = 3.0 if f == 0 else 0.1
		bar_mats[1].emission_energy_multiplier = 0.1 if f == 0 else 3.0
	spin += speed * delta / float(SPECS[kind].radius)
	for i in wheels.size():
		var front: bool = "f" == str(wheels[i].name).to_lower().substr(wheels[i].name.length() - 2, 1) or "Front" in str(wheels[i].name)
		var ang := steer * 0.5 if (front and not ai) else 0.0
		var pb: Basis = pbs[i]
		wheels[i].transform.basis = pb.inverse() * Basis(Vector3.UP, ang) * pb * rest[i] * Basis(axes[i], spin)
	var accel := (speed - before) / maxf(delta, 0.001)
	tilt = lerpf(tilt, clampf(-accel * 0.0035, -0.05, 0.05), 6.0 * delta)
	model.rotation.x = tilt
	model.rotation.z = steer * clampf(speed / 20.0, 0.0, 1.0) * 0.035
