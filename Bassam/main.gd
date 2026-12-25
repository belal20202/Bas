extends Node3D

const KEYS := {"up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "use": [KEY_F], "run": [KEY_SHIFT], "jump": [KEY_SPACE], "menu": [KEY_ESCAPE], "shop": [KEY_B], "cam": [KEY_C], "radio": [KEY_R]}
const ITEMS := [["هاتشباك بيضاء", 25000, "hatch", Color("f2f2f0")], ["هاتشباك سوداء", 28000, "hatch", Color("17181a")], ["شاحنة توصيل", 40000, "truck", Color.WHITE], ["فيراري حمراء", 120000, "ferrari", Color("c01018")], ["فيراري صفراء", 130000, "ferrari", Color("f2c500")], ["فيراري سوداء", 140000, "ferrari", Color("0d0d0f")], ["ملابس حمراء", 5000, "", Color(1, 0.4, 0.4)], ["ملابس زرقاء", 5000, "", Color(0.45, 0.6, 1)], ["تصليح أقرب سيارة", 1500, "repair", Color.WHITE]]
const EDGES := [-64, -38, -13, 13, 38, 64]
const DISTRICTS := [
	["الكاظمية", ["brick", "shanasheel"], Color(1.0, 0.95, 0.85), 0.10, "dome"],
	["الشعلة", ["plaster", "modern"], Color(0.93, 0.9, 0.86), 0.06, "market"],
	["الحرية", ["plaster", "modern"], Color(0.95, 0.9, 0.85), 0.08, "obelisk"],
	["الأعظمية", ["brick", "plaster"], Color(1.0, 0.92, 0.82), 0.12, "dome"],
	["الوزيرية", ["brick", "shanasheel"], Color(0.98, 0.92, 0.84), 0.10, "tower"],
	["الغزالية", ["plaster", "brick"], Color(0.94, 0.92, 0.86), 0.10, "market"],
	["الحارثية", ["modern", "plaster"], Color(0.9, 0.95, 0.9), 0.18, "tower"],
	["الصالحية", ["brick", "shanasheel"], Color(1.0, 0.94, 0.86), 0.10, "obelisk"],
	["باب المعظم", ["shanasheel", "brick"], Color(0.98, 0.9, 0.8), 0.06, "market"],
	["الشعب", ["modern", "plaster"], Color(0.9, 0.9, 0.92), 0.08, "tower"],
	["الجامعة", ["plaster", "modern"], Color(0.92, 0.95, 0.9), 0.22, "tower"],
	["المنصور", ["modern", "plaster"], Color(0.9, 0.95, 0.9), 0.20, "tower"],
	["الكرادة", ["brick", "plaster"], Color(1.0, 0.95, 0.88), 0.12, "market"],
	["الجادرية", ["plaster", "modern"], Color(0.88, 0.96, 0.88), 0.32, "obelisk"],
	["مدينة الصدر", ["plaster", "modern"], Color(0.92, 0.88, 0.82), 0.05, "market"],
	["العامرية", ["plaster", "brick"], Color(0.95, 0.92, 0.84), 0.10, "dome"],
	["اليرموك", ["modern", "plaster"], Color(0.9, 0.92, 0.95), 0.15, "dome"],
	["المأمون", ["plaster", "modern"], Color(0.93, 0.93, 0.88), 0.14, "obelisk"],
	["البتاوين", ["shanasheel", "plaster"], Color(0.97, 0.9, 0.8), 0.06, "market"],
	["بغداد الجديدة", ["modern", "plaster"], Color(0.9, 0.9, 0.9), 0.10, "tower"],
	["الدورة", ["modern", "plaster"], Color(0.88, 0.88, 0.86), 0.05, "dome"],
	["البياع", ["plaster", "modern"], Color(0.93, 0.9, 0.86), 0.08, "market"],
	["الرشيد", ["plaster", "brick"], Color(0.94, 0.9, 0.84), 0.10, "obelisk"],
	["السيدية", ["plaster", "modern"], Color(0.92, 0.9, 0.86), 0.10, "dome"],
	["زيونة", ["modern", "plaster"], Color(0.92, 0.92, 0.9), 0.10, "tower"],
]
const SEASONS := ["الشتاء", "الربيع", "الصيف", "الخريف"]
const WEATHER := ["صافي", "مطر", "ثلج", "غبار"]

var player = preload("res://player.gd").new()
var missions = preload("res://missions.gd").new()
var sfx = preload("res://sfx.gd").new()
var hud = preload("res://hud.gd").new()
var cars := []
var car = null
var sun := DirectionalLight3D.new()
var env := Environment.new()
var cam := Camera3D.new()
var marker: Node3D
var drops := CPUParticles3D.new()
var hour := 9.0
var weather_time := 60.0
var props := []
var chunks := {}
var yaw := 0.0
var pitch := 0.25
var idle := 0.0
var weather := 0
var season := 0
var director = preload("res://director.gd").new()
var cam_mode := 0
var look_off := 0.0
var stations := {}

func _ready() -> void:
	for a in KEYS:
		InputMap.add_action(a)
		for k in KEYS[a]:
			var e = InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	build_city()
	player.sfx = sfx
	director.main = self
	add_child(director)
	add_child(player)
	for i in 8:
		var c := spawn_car(["hatch", "hatch", "truck", "hatch"][i % 4], Vector3((i - 4) * 60 + 4, 0, 8), Car.COLORS.pick_random())
	for i in 14:
		var c := spawn_car(["hatch", "hatch", "truck"][i % 3], Vector3.ZERO, Car.COLORS.pick_random())
		c.ai = true
		c.place_near(Vector3.ZERO)
	for i in 40:
		var n = preload("res://npc.gd").new()
		n.position = Vector3(randi_range(-8, 8) * 30 + 4, 0, randf_range(-240, 240))
		add_child(n)
	hud.main = self
	var we = WorldEnvironment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = ProceduralSkyMaterial.new()
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.007
	env.fog_sky_affect = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment = env
	sun.shadow_enabled = Settings.shadows()
	for n in [we, sun, cam, drops, sfx, hud]:
		add_child(n)
	cam.current = true
	drops.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drops.emission_box_extents = Vector3(30, 1, 30)
	drops.amount = 900
	drops.direction = Vector3.DOWN
	drops.spread = 5.0
	marker = Util.box(self, Vector3(2, 14, 2), Vector3.ZERO, Color(1, 0.85, 0, 0.5))
	marker.mesh.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stream(Vector3.ZERO, 200)
	Settings.apply_volume()
	missions.load_game()
	hour = missions.hour
	dress(missions.outfit)
	for i in missions.owned.size():
		var o = missions.owned[i]
		if o is Array:
			spawn_car(o[0], Vector3(-4, 0, 8 + i * 6), o[1])
	var mo: int = Time.get_date_dict_from_system().month
	season = 0 if mo == 12 or mo <= 2 else (1 if mo <= 5 else (2 if mo <= 9 else 3))
	set_weather(pick_weather())

static func zone(cx: int, cz: int) -> int:
	var zx := 0
	var zz := 0
	for t in [-38, -13, 13, 38]:
		if cx >= t:
			zx += 1
		if cz >= t:
			zz += 1
	return zz * 5 + zx

static func landmark_cell(zi: int) -> Vector2i:
	var zx := zi % 5
	var zz := zi / 5
	return Vector2i(floori((EDGES[zx] + EDGES[zx + 1]) / 2.0) - 4, floori((EDGES[zz] + EDGES[zz + 1]) / 2.0) - 4)

func go_menu() -> void:
	missions.save()
	get_tree().change_scene_to_file("res://menu.tscn")

func zone_at(p: Vector3) -> int:
	return zone(floori(p.x / 30.0), floori(p.z / 30.0))

func pick_weather() -> int:
	var r := randf()
	if season == 0:
		return 1 if r < 0.38 else (2 if r < 0.40 else 0)
	if season == 1:
		return 1 if r < 0.12 else (3 if r < 0.20 else 0)
	if season == 2:
		return 3 if r < 0.12 else 0
	return 1 if r < 0.12 else (3 if r < 0.18 else 0)

func build_city() -> void:
	Util.box(self, Vector3(3900, 1, 3900), Vector3(0, -0.5, 0), Color("3a3d42"), true)
	for s in [-1, 1]:
		Util.box(self, Vector3(3900, 6, 1), Vector3(0, 3, s * 1950), Color("6b5b45"), true)
		Util.box(self, Vector3(1, 6, 3900), Vector3(s * 1950, 3, 0), Color("6b5b45"), true)

func set_weather(w: int) -> void:
	weather = w
	drops.emitting = w == 1 or w == 2
	var m = SphereMesh.new() if w == 2 else BoxMesh.new()
	if w == 2:
		m.radius = 0.08
		m.height = 0.16
	else:
		m.size = Vector3(0.03, 0.6, 0.03)
	drops.mesh = m
	drops.lifetime = 5.0 if w == 2 else 1.0
	drops.gravity = Vector3(0, -1 if w == 2 else -25, 0)
	drops.initial_velocity_min = 3.0 if w == 2 else 10.0
	drops.initial_velocity_max = drops.initial_velocity_min
	if w == 1:
		sfx.rain.play()
	else:
		sfx.rain.stop()

func toggle_car() -> void:
	if car:
		car.active = false
		car.speed = 0.0
		player.position = car.position + car.transform.basis.x * 2.5
		car = null
		sfx.engine.stop()
	else:
		for c in cars:
			if not c.police and c.position.distance_to(player.position) < 5:
				car = c
				car.ai = false
				car.active = true
				sfx.engine.play()
				break
	hud.set_driving(car != null)
	sfx.set_music_paused(car == null)
	yaw = car.rotation.y if car else player.rotation.y
	player.active = car == null
	player.visible = car == null
	player.get_child(player.get_child_count() - 1).disabled = car != null

func _process(delta: float) -> void:
	weather_time -= delta
	if weather_time <= 0:
		weather_time = randf_range(60, 120)
		set_weather(pick_weather())
	if Input.is_action_just_pressed("shop"):
		hud.shop.visible = not hud.shop.visible
	if car and absf(car.speed) > 5.0:
		var push: Vector3 = -car.basis.z * signf(car.speed)
		for n in get_tree().get_nodes_in_group("npc"):
			if not n.down and n.position.distance_to(car.position) < 2.6:
				n.hit(push)
				if n != director.thief:
					director.crime(1.6)
		for p in props.duplicate():
			if p.position.distance_to(car.position) < 2.6:
				props.erase(p)
				var axis := Vector3.UP.cross(push).normalized()
				create_tween().tween_property(p, "quaternion", Quaternion(axis, 1.45) * p.quaternion, 0.5)
				car.speed *= 0.6
				director.crime(0.4)
	missions.hour = hour
	if Input.is_action_just_pressed("menu"):
		hud.toggle_pause()
	var dark := hour < 5.5 or hour > 18.5
	for c in cars:
		var lit: bool = dark and c.position.distance_to(player.position if not car else car.position) < 60.0
		if c.night != lit:
			c.night = lit
		if c.ai and c.visible and c.position.distance_to(player.position if not car else car.position) > 260.0:
			c.place_near(player.position if not car else car.position)
	var here: Vector3 = car.position if car else player.position
	stream(here, 1)
	for n in get_tree().get_nodes_in_group("npc"):
		if not n.down and n.position.distance_to(here) > 150:
			var along := randf_range(-90, 90)
			var lane := roundf((here.x + randf_range(-60, 60)) / 30.0) * 30 + 4
			n.position = Vector3(clampf(lane, -1900, 1900), 0, clampf(here.z + along, -1900, 1900))
			n.dir = Vector3.FORWARD if randf() < 0.5 else Vector3.BACK
	if Input.is_action_just_pressed("use"):
		toggle_car()
	hour = fmod(hour + delta / 10.0, 24.0)
	var light = clampf(sin((hour - 6.0) / 12.0 * PI), 0.0, 1.0)
	sun.rotation_degrees = Vector3(-20 - light * 55, 35, 0)
	var tops := [Color("4a7bc0"), Color("3f74c4"), Color("5b8fd6"), Color("4a7bc0")]
	var hors := [Color("c9d3dc"), Color("d9c9a8"), Color("efd9ae"), Color("d9c9a8")]
	var day_top: Color = tops[season]
	var day_hor: Color = hors[season]
	var fog_target := 0.007
	var sun_mul: float = [0.85, 1.0, 1.25, 0.95][season]
	if weather == 1 or weather == 2:
		day_top = Color("6b737e")
		day_hor = Color("9aa0a6")
		fog_target = 0.011
		sun_mul = 0.45
	elif weather == 3:
		day_top = Color("b8935a")
		day_hor = Color("d2b27c")
		fog_target = 0.02
		sun_mul = 0.55
	env.fog_density = lerpf(env.fog_density, fog_target, delta * 0.5)
	sun.light_energy = light * 1.1 * sun_mul
	var sky: ProceduralSkyMaterial = env.sky.sky_material
	var top := Color("060a1a").lerp(day_top, light)
	var horizon := Color("18203a").lerp(day_hor, light)
	sky.sky_top_color = top
	sky.sky_horizon_color = horizon
	sky.ground_horizon_color = horizon
	sky.ground_bottom_color = horizon.darkened(0.5)
	env.fog_light_color = horizon
	env.ambient_light_color = Color("39446e").lerp(Color("b9b4a8"), light)

	var focus = car if car else player
	var drag: Vector2 = hud.look
	hud.look = Vector2.ZERO
	idle = 0.0 if drag != Vector2.ZERO else idle + delta
	yaw -= drag.x * 0.005
	pitch = clampf(pitch + drag.y * 0.003, 0.05, 0.9)
	if car and idle > 0.8:
		yaw = lerp_angle(yaw, car.rotation.y, 5.0 * delta)
	player.yaw = yaw
	var head: Vector3 = focus.position + Vector3(0, 2.0 if car else 1.6, 0)
	var dist := 8.0 if car else 3.8
	var want := head + Vector3(0, sin(pitch), cos(pitch)).rotated(Vector3.UP, yaw) * dist
	var query := PhysicsRayQueryParameters3D.create(head, want)
	query.exclude = [player.get_rid()] + ([car.get_rid()] if car else [])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	cam.position = hit.position.lerp(head, 0.1) if hit else want
	cam.look_at(head)
	if Input.is_action_just_pressed("cam"):
		cam_mode = 1 - cam_mode
	if Input.is_action_just_pressed("radio"):
		hud.toggle_music(sfx)
	look_off = clampf(look_off - drag.x * 0.004, -1.4, 1.4)
	if drag == Vector2.ZERO:
		look_off = lerpf(look_off, 0.0, 3.0 * delta)
	if car and cam_mode == 1:
		cam.position = car.position + car.basis * Vector3(0, car.eye, car.eye_z)
		cam.rotation = Vector3(-0.03, car.rotation.y + look_off, 0)
	drops.position = focus.position + Vector3(0, 14, 0)
	if car:
		sfx.engine.pitch_scale = lerpf(sfx.engine.pitch_scale, 0.8 + absf(car.speed) / 18.0, 4.0 * delta)

	director.tick(delta, focus)
	var near_car := false
	if car == null:
		for c in cars:
			if not c.police and c.visible and c.position.distance_to(player.position) < 5.0:
				near_car = true
				break
	hud.set_use(near_car)
	hud.radar.pos = focus.position
	hud.radar.yaw = yaw
	hud.radar.stations = stations.values()
	hud.radar.queue_redraw()
	hud.money.text = "%s دينار" % commas(missions.money)
	hud.info.text = "%02d:%02d   %s  -  %s" % [int(hour), int(fmod(hour, 1.0) * 60), SEASONS[season], WEATHER[weather]]

func commas(n: int) -> String:
	var t := str(n)
	for i in range(t.length() - 3, 0, -3):
		t = t.insert(i, ",")
	return t

func spawn_car(kind: String, at: Vector3, color: Color, is_police := false) -> Car:
	var c := Car.new()
	c.kind = kind
	c.color = color
	c.position = at
	c.police = is_police
	c.crashed.connect(func(v, o): director.on_crash(c, v, o))
	add_child(c)
	cars.append(c)
	return c

func dress(color: Color) -> void:
	for mesh in player.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.mesh.surface_get_material(i)
			if mat and str(mat.resource_name).ends_with("_body"):
				var d = mat.duplicate()
				d.albedo_color = color
				mesh.set_surface_override_material(i, d)

func buy(item: Array) -> void:
	if missions.money < item[1] or car:
		return
	missions.money -= item[1]
	if item[2] == "repair":
		var best: Car = null
		for c in cars:
			if not c.ai and not c.police and (best == null or c.position.distance_to(player.position) < best.position.distance_to(player.position)):
				best = c
		if best:
			best.health = 100.0
			best.fuel = 100.0
		hud.toast("انصلحت السيارة وانعبّت بنزين", 2.5)
	elif item[2] == "":
		missions.outfit = item[3]
		dress(item[3])
	else:
		missions.owned.append([item[2], item[3]])
		spawn_car(item[2], player.position + Vector3(5, 0, 0), item[3])
	missions.save()
	hud.shop.visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		missions.save()

func stream(center: Vector3, budget: int) -> void:
	var cx := floori(center.x / 30.0)
	var cz := floori(center.z / 30.0)
	for key in chunks.keys():
		if maxi(absi(key.x - cx), absi(key.y - cz)) > 6:
			chunks[key].queue_free()
			chunks.erase(key)
			break
	for ring in 6:
		for x in range(cx - ring, cx + ring + 1):
			for z in range(cz - ring, cz + ring + 1):
				var key := Vector2i(x, z)
				if budget <= 0:
					return
				if x < -64 or x > 63 or z < -64 or z > 63 or chunks.has(key):
					continue
				chunks[key] = build_chunk(x, z)
				budget -= 1

func build_chunk(x: int, z: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var p := Vector3(x * 30 + 15, 0, z * 30 + 15)
	if x >= 2 and x < 4 and z >= 2 and z < 4:
		Util.box(root, Vector3(30, 0.3, 30), p, Color("2477a8"), true)
		return root
	for i in 3:
		for j in 3:
			if i == 0 or j == 0:
				var piece := "junction" if i == 0 and j == 0 else "road"
				Util.surface(root, Vector2(10, 10), Vector3(x * 30 + i * 10, 0.02, z * 30 + j * 10), piece, Vector2.ONE, PI / 2 if j == 0 and i != 0 else 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(x, z))
	var dz: Array = DISTRICTS[zone(x, z)]
	Util.surface(root, Vector2(20, 20), p + Vector3(0, 0.11, 0), "pave", Vector2(5, 5), 0.0, dz[2])
	for b in [-38, -13, 13, 38]:
		if x == b and posmod(z, 5) == 2:
			road_sign(root, Vector3(b * 30, 0, z * 30 + 7.5), PI / 2, DISTRICTS[zone(b - 1, z)][0], DISTRICTS[zone(b, z)][0])
		if z == b and posmod(x, 5) == 2:
			road_sign(root, Vector3(x * 30 + 7.5, 0, b * 30), 0.0, DISTRICTS[zone(x, b - 1)][0], DISTRICTS[zone(x, b)][0])
	if landmark_cell(zone(x, z)) == Vector2i(x, z):
		build_landmark(root, p, dz[4], dz[0])
		return root
	if is_station(x, z):
		build_station(root, p)
		stations[Vector2i(x, z)] = p
		return root
	if r.randf() < dz[3]:
		var lawn := City.mesh(root, QuadMesh.new(), p + Vector3(0, 0.13, 0), City.mat("grass", Vector2(6, 6)))
		lawn.scale = Vector3(17, 17, 1)
		lawn.rotation.x = -PI / 2
		for i in 6:
			City.palm(root, p + Vector3((i % 3 - 1) * 5.5, 0, (i / 3) * 8 - 4))
	else:
		var styles := ["brick", "shanasheel", "plaster", "modern"]
		var style: String = dz[1][r.randi() % dz[1].size()] if r.randf() < 0.85 else styles[r.randi() % 4]
		City.building(root, p, style, r.randi_range(2, 4))
		var block := StaticBody3D.new()
		Util.collider(block, Vector3(11, 9, 11), p + Vector3(0, 4.5, 0))
		root.add_child(block)
		var sign := Label3D.new()
		sign.text = ["مخبز", "صيدلية", "كباب", "چايخانة", "أسواق", "مكتبة"][r.randi() % 6]
		sign.font = load("res://assets/fonts/bold.tres")
		sign.font_size = 96
		sign.pixel_size = 0.008
		sign.outline_size = 12
		sign.visibility_range_end = 70.0
		sign.position = p + Vector3(0, 3.0, 5.62)
		sign.set_meta("name", sign.text)
		sign.add_to_group("shopsign")
		root.add_child(sign)
	if posmod(x, 4) == 1 and posmod(z, 4) == 1:
		street_pole(root, p + Vector3(-9.5, 0, -9.5), dz[0])
	var lamp := Util.model(root, "streetlight", p + Vector3(9.5, 0.1, 9.5), 4.5)
	props.append(lamp)
	lamp.tree_exiting.connect(func(): props.erase(lamp))
	City.palm(root, p + Vector3(-9, 0, 9))
	City.palm(root, p + Vector3(9, 0, -9))
	return root

func shape(parent: Node, mesh: Mesh, pos: Vector3, color: Color, metal := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	var mt := StandardMaterial3D.new()
	mt.albedo_color = color
	mt.metallic = metal
	mt.roughness = 0.35 if metal > 0.0 else 0.85
	n.material_override = mt
	n.position = pos
	n.visibility_range_end = 450.0
	parent.add_child(n)
	return n

func street_pole(parent: Node, at: Vector3, name: String) -> void:
	Util.box(parent, Vector3(0.15, 3.4, 0.15), at + Vector3(0, 1.7, 0), Color("6b6f76"))
	Util.box(parent, Vector3(2.0, 0.6, 0.08), at + Vector3(0, 3.2, 0), Color("0b6b3a"))
	var l := Label3D.new()
	l.text = "حي " + name
	l.font = load("res://assets/fonts/bold.tres")
	l.font_size = 64
	l.pixel_size = 0.0065
	l.double_sided = true
	l.position = at + Vector3(0, 3.2, 0.06)
	l.visibility_range_end = 90.0
	parent.add_child(l)
	var l2: Label3D = l.duplicate()
	l2.position = at + Vector3(0, 3.2, -0.06)
	l2.rotation.y = PI
	parent.add_child(l2)

func build_landmark(root: Node3D, p: Vector3, kind: String, name: String) -> void:
	var gold := Color("e0b23a")
	var title := ""
	var top := 14.0
	match kind:
		"dome":
			title = "جامع " + name
			Util.box(root, Vector3(16, 7, 16), p + Vector3(0, 3.5, 0), Color("e6dcc6"), true)
			var drum := CylinderMesh.new()
			drum.top_radius = 5.0
			drum.bottom_radius = 5.5
			drum.height = 3.0
			shape(root, drum, p + Vector3(0, 8.5, 0), Color("d8ccb0"))
			var dome := SphereMesh.new()
			dome.radius = 5.0
			dome.height = 10.0
			shape(root, dome, p + Vector3(0, 10.0, 0), gold, 0.8)
			for sx in [-9.5, 9.5]:
				var mn := CylinderMesh.new()
				mn.top_radius = 0.7
				mn.bottom_radius = 0.9
				mn.height = 24.0
				shape(root, mn, p + Vector3(sx, 12.0, 9.5), Color("d9cfb8"))
				var cap := CylinderMesh.new()
				cap.top_radius = 0.0
				cap.bottom_radius = 1.0
				cap.height = 3.0
				shape(root, cap, p + Vector3(sx, 25.5, 9.5), gold, 0.8)
			top = 28.0
		"tower":
			title = "برج " + name
			Util.box(root, Vector3(8, 34, 8), p + Vector3(0, 17, 0), Color("aeb4bb"), true)
			var disc := CylinderMesh.new()
			disc.top_radius = 6.0
			disc.bottom_radius = 6.0
			disc.height = 3.0
			shape(root, disc, p + Vector3(0, 36, 0), Color("6f7782"))
			var spire := CylinderMesh.new()
			spire.top_radius = 0.1
			spire.bottom_radius = 0.4
			spire.height = 12.0
			shape(root, spire, p + Vector3(0, 43, 0), Color("c9ccd1"), 0.7)
			top = 50.0
		"obelisk":
			title = "نصب " + name
			Util.box(root, Vector3(18, 1, 18), p + Vector3(0, 0.5, 0), Color("c8c0b0"), true)
			Util.box(root, Vector3(13, 1, 13), p + Vector3(0, 1.5, 0), Color("d6cfc0"), true)
			var ob := CylinderMesh.new()
			ob.top_radius = 0.5
			ob.bottom_radius = 3.2
			ob.height = 26.0
			shape(root, ob, p + Vector3(0, 15, 0), Color("e8e2d4"))
			var star := SphereMesh.new()
			star.radius = 1.2
			star.height = 2.4
			shape(root, star, p + Vector3(0, 29, 0), gold, 0.8)
			top = 33.0
		_:
			title = "سوق " + name
			Util.box(root, Vector3(20, 0.2, 14), p + Vector3(0, 0.1, 0), Color("b9a98a"))
			for i in 6:
				Util.box(root, Vector3(3.2, 0.2, 13), p + Vector3(-8.0 + i * 3.2, 4.0, 0), Color("c0392b") if i % 2 == 0 else Color("f0e9d8"))
			for sx in [-9.5, 9.5]:
				for sz in [-6.0, 6.0]:
					Util.box(root, Vector3(0.25, 4, 0.25), p + Vector3(sx, 2, sz), Color("6b4f33"))
			for i in 5:
				Util.box(root, Vector3(1.6, 1.0, 1.2), p + Vector3(-7.0 + i * 3.5, 0.6, -2.0 + (i % 2) * 4.0), Color.from_hsv(i / 5.0, 0.6, 0.85), true)
			top = 9.0
	var l := Label3D.new()
	l.text = title
	l.font = load("res://assets/fonts/bold.tres")
	l.font_size = 120
	l.pixel_size = 0.014
	l.outline_size = 16
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color("ffe08a")
	l.position = p + Vector3(0, top + 4.0, 0)
	l.visibility_range_end = 600.0
	root.add_child(l)

func road_sign(parent: Node, at: Vector3, turn: float, front: String, back: String) -> void:
	var root := Node3D.new()
	root.position = Vector3(at.x - (7.5 if turn != 0.0 else 0.0) * 0.0, 0, at.z)
	root.position -= Vector3(0, 0, 7.5) if turn != 0.0 else Vector3(7.5, 0, 0)
	root.rotation.y = turn
	parent.add_child(root)
	for x in [-5.6, 5.6]:
		Util.box(root, Vector3(0.3, 7.5, 0.3), Vector3(x, 3.75, 0), Color("8a8f98"), true)
	Util.box(root, Vector3(11.5, 0.25, 0.25), Vector3(0, 7.4, 0), Color("8a8f98"))
	Util.box(root, Vector3(7.2, 1.9, 0.1), Vector3(0, 6.3, 0), Color.WHITE)
	Util.box(root, Vector3(7.0, 1.7, 0.14), Vector3(0, 6.3, 0), Color("0b6b3a"))
	for face in [[1.0, front, 0.0], [-1.0, back, PI]]:
		var l := Label3D.new()
		l.text = face[1]
		l.font = load("res://assets/fonts/bold.tres")
		l.font_size = 160
		l.pixel_size = 0.0075
		l.double_sided = false
		l.position = Vector3(0, 6.3, 0.09 * face[0])
		l.rotation.y = face[2]
		root.add_child(l)

static func is_station(x: int, z: int) -> bool:
	if x >= 2 and x < 4 and z >= 2 and z < 4:
		return false
	return (x == -1 and z == 0) or posmod((x * 73856093) ^ (z * 19349663), 21) == 0

func build_station(root: Node3D, p: Vector3) -> void:
	for dx in [-6.0, 6.0]:
		for dz in [-3.5, 3.5]:
			Util.box(root, Vector3(0.4, 4.5, 0.4), p + Vector3(dx, 2.25, dz), Color("d8d8d8"), true)
	Util.box(root, Vector3(15, 0.5, 9), p + Vector3(0, 4.7, 0), Color("1f7a3a"))
	for dx in [-3.0, 3.0]:
		Util.box(root, Vector3(0.9, 1.5, 0.7), p + Vector3(dx, 0.85, 0), Color("c9c9c9"), true)
	Util.box(root, Vector3(8, 3.2, 5), p + Vector3(0, 1.6, -9), Color("e9e2d2"), true)
	var l := Label3D.new()
	l.text = "بنزين"
	l.font = load("res://assets/fonts/bold.tres")
	l.font_size = 160
	l.pixel_size = 0.01
	l.modulate = Color("7dff9a")
	l.outline_size = 14
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = p + Vector3(0, 7.5, 0)
	root.add_child(l)
