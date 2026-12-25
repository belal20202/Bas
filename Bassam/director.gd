extends Node

const TYPES := ["deliver", "taxi", "race", "chase"]
const STORY := [
	["أبو حيدر", "هلا بسام! آني أبو حيدر، صاحب الفرن. هاي الطلبية لازم توصل بوقتها. خلي أشوف شغلك وبعدين أديك شغل أكثر.", "كفو! بدينا نعتمد عليك."],
	["سلمى", "هلا بسام، آني سلمى من مكتب التكسي. اكو زبون ينطرك. خذه ووصّله بسرعة، والبخشيش على قد السرعة.", "الزبون انبسط! المكتب راح يتصل بيك أكثر."],
	["نوري", "سمعت إنك تسوق زين. تعال نتسابق، أربع نقاط، وآني أسبقك مثل كل مرة!", "سباق نظيف والله. المرة الجاية أفوز آني."],
	["المقدم كريم", "اكو حرامي سرق سيارة وهرب. الحكه وخليك وره لحد ما نمسكه. وانتبه، لا تدعس أحد.", "كفو! بس التزم بالقانون يا بسام."],
	["أبو حيدر", "الزباين كثروا والفرن زحمة. وصّل هاي الطلبية قبل ما تبرد.", "الله يخليك يا بسام."],
	["سلمى", "اكو وفد سياحي وصل ويريد جولة. خذهم لوجهتهم وما تتأخر.", "السواح كتبولك تقييم حلو."],
	["نوري", "هالمرة الجائزة أكبر. إذا تفوز، أعترف إنك أحسن مني.", "أعترف، أنت أسرع سواق ببغداد."],
	["المقدم كريم", "اكو عصابة تهرب بسيارة. الحكهم، هاي المهمة إلك.", "كفو بسام. بغداد تريد أمثالك."],
]

var main
var type := ""
var stage := 0
var targets := []
var timer := 0.0
var prog := 0.0
var reward := 0
var title := ""
var need_car := false
var flee: Car
var passenger: Node3D
var running := false
var pause := 3.0
var target_pos := Vector3(0, -100, 0)
var wanted := 0
var heat := 0.0
var police := []
var clean_t := 0.0
var busted_t := 0.0
var event_t := 70.0
var event_objs := []
var thief: Node3D
var thief_t := 0.0
var last_hour := -1
var last_zone := -1
var refuel_note := 0.0

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func district(p: Vector3) -> String:
	return main.DISTRICTS[main.zone_at(p)][0]

func pick(center: Vector3, lo: float, hi: float) -> Vector3:
	for i in 40:
		var a := randf() * TAU
		var d := randf_range(lo, hi)
		var p := center + Vector3(cos(a) * d, 0, sin(a) * d)
		p = Vector3(roundf(p.x / 30.0) * 30.0, 0, roundf(p.z / 30.0) * 30.0).clamp(Vector3(-1800, 0, -1800), Vector3(1800, 0, 1800))
		if p.x > 50 and p.x < 130 and p.z > 50 and p.z < 130:
			continue
		return p
	return Vector3(30, 0, 30)

func begin() -> void:
	var idx: int = main.missions.index
	type = TYPES[idx % TYPES.size()]
	var focus: Node3D = main.car if main.car else main.player
	var c: Vector3 = focus.position
	stage = 0
	prog = 0.0
	targets = []
	need_car = false
	match type:
		"deliver":
			targets = [pick(c, 120, 260)]
			timer = flat(c, targets[0]) / 5.0 + 25.0
			title = "وصّل الطلبية لحي %s" % district(targets[0])
			reward = 6000
		"taxi":
			var a := pick(c, 60, 150)
			targets = [a, pick(a, 200, 420)]
			need_car = true
			title = "خذ الزبون ووصّله لحي %s" % district(targets[1])
			reward = 9000
			passenger = preload("res://npc.gd").new()
			passenger.position = a + Vector3(7, 0, 7)
			passenger.set_process(false)
			main.add_child(passenger)
		"race":
			var p := c
			var total := 0.0
			for i in 4:
				var q := pick(p, 90, 150)
				total += flat(p, q)
				targets.append(q)
				p = q
			timer = total / 10.5 + 18.0
			need_car = true
			title = "سباق نوري"
			reward = 14000
		"chase":
			var f := pick(c, 110, 150)
			flee = main.spawn_car("hatch", f, Car.COLORS.pick_random())
			flee.ai = true
			flee.ai_speed = 13.0
			flee.place_at(f, Vector3(1, 0, 0))
			targets = [f]
			timer = 90.0
			need_car = true
			title = "الحك السيارة الهاربة"
			reward = 18000
	reward += mini(idx * 150, 6000)
	running = true
	var line: Array = STORY[idx] if idx < STORY.size() else ["سلمى", "اكو مهمة جديدة: %s." % title, "شغلك نظيف يا بسام!"]
	main.hud.say(line[0], line[1], 2.5)

func end_mission() -> void:
	if is_instance_valid(passenger):
		passenger.queue_free()
	passenger = null
	if is_instance_valid(flee):
		flee.ai_speed = 9.0
	flee = null
	running = false
	target_pos = Vector3(0, -100, 0)

func success() -> void:
	var m = main.missions
	m.money += reward
	var idx: int = m.index
	m.index += 1
	m.save()
	main.sfx.win.play()
	main.hud.toast("خلصت المهمة!  +%s دينار" % main.commas(reward), 4.0)
	var line: Array = STORY[idx] if idx < STORY.size() else ["سلمى", "", "شغلك نظيف يا بسام!"]
	main.hud.say(line[0], line[2], 2.0)
	end_mission()
	pause = 5.0

func fail(msg: String) -> void:
	main.hud.toast(msg, 3.5)
	end_mission()
	pause = 4.0

func update_mission(delta: float, focus: Node3D) -> void:
	var f: Vector3 = focus.position
	var car = main.car
	match type:
		"deliver":
			timer -= delta
			target_pos = targets[0]
			if flat(f, target_pos) < 5.0:
				success()
			elif timer <= 0.0:
				fail("خلص الوقت! خسرت المهمة")
		"taxi":
			if stage == 0:
				target_pos = targets[0]
				if car and flat(f, target_pos) < 10.0 and absf(car.speed) < 6.0:
					stage = 1
					passenger.visible = false
					timer = flat(f, targets[1]) / 9.0 + 20.0
					main.hud.toast("ركب الزبون. وصّله بسرعة!", 3.0)
			else:
				target_pos = targets[1]
				timer -= delta
				if not car:
					fail("نزلت من السيارة وطار الزبون")
				elif flat(f, target_pos) < 10.0 and absf(car.speed) < 8.0:
					reward += int(timer * 25.0)
					success()
				elif timer <= 0.0:
					fail("تأخرت، الزبون نزل وراح")
		"race":
			timer -= delta
			target_pos = targets[stage]
			if car and flat(f, target_pos) < 10.0:
				stage += 1
				main.sfx.win.play()
				if stage >= targets.size():
					var t := snappedf(timer, 0.1)
					var best: Dictionary = main.missions.best
					if t > best.get("race", 0.0):
						best["race"] = t
						main.hud.toast("رقم قياسي جديد! باقي %s ثانية" % t, 3.0)
					success()
			elif timer <= 0.0:
				fail("خسرت السباق، نوري سبقك")
		"chase":
			timer -= delta
			if not is_instance_valid(flee):
				fail("ضاعت منك السيارة")
				return
			target_pos = flee.position
			var d := flat(f, flee.position)
			if car and d < 16.0:
				prog += delta
			if prog >= 10.0:
				flee.ai_speed = 0.0
				success()
			elif d > 160.0 or timer <= 0.0:
				fail("الحرامي هرب منك")

func crime(amount: float) -> void:
	heat = minf(heat + amount, 9.0)
	var w := clampi(ceili(heat / 3.0), 0, 3)
	if w > wanted:
		main.hud.toast("الشرطة وراك!", 2.5)
	wanted = maxi(w, wanted)
	clean_t = 0.0

func on_crash(c: Car, _v: float, other) -> void:
	if c != main.car or c.police:
		return
	if other is Car and not other.police:
		crime(0.9)

func spawn_police(focus: Node3D) -> void:
	var c: Car = main.spawn_car("hatch", Vector3.ZERO, Color("1c2a5a"), true)
	c.place_near(focus.position)
	c.pursue = focus
	police.append(c)

func clear_wanted() -> void:
	for p in police:
		if is_instance_valid(p):
			main.cars.erase(p)
			p.queue_free()
	police = []
	wanted = 0
	heat = 0.0
	busted_t = 0.0
	main.sfx.siren.stop()

func busted() -> void:
	var fine: int = int(main.missions.money * 0.15) + 500
	main.missions.money = maxi(0, main.missions.money - fine)
	main.hud.toast("مسكتك الشرطة! غرامة %s دينار" % main.commas(fine), 4.0)
	if main.car:
		main.toggle_car()
	main.player.position = Vector3(0, 0, 8)
	clear_wanted()
	if running:
		end_mission()
		pause = 5.0

func update_police(delta: float, focus: Node3D) -> void:
	if wanted > 0:
		heat = maxf(0.0, heat - delta * 0.08)
		wanted = clampi(ceili(heat / 3.0), 0, 3)
		if wanted == 0:
			clear_wanted()
			main.hud.toast("الشرطة ضيّعتك", 3.0)
			return
		while police.size() < wanted + 1:
			spawn_police(focus)
		var near := false
		var caught := false
		var spd: float = absf(main.car.speed) if main.car else main.player.velocity.length()
		for p in police:
			p.pursue = focus
			p.ai_speed = 15.0 + wanted * 2.0
			var d := flat(p.position, focus.position)
			if d < 100.0:
				near = true
			if d > 260.0:
				p.place_near(focus.position)
			if d < 7.0 and spd < 4.5:
				caught = true
		busted_t = busted_t + delta if caught else maxf(0.0, busted_t - delta * 1.5)
		if busted_t > 2.5:
			busted()
			return
		clean_t = 0.0 if near else clean_t + delta
		if clean_t > 12.0:
			clear_wanted()
			main.hud.toast("فلتّ من الشرطة!", 3.0)
		elif near and not main.sfx.siren.playing:
			main.sfx.siren.play()
		elif not near:
			main.sfx.siren.stop()

func update_refuel(delta: float) -> void:
	var car = main.car
	if not car or car.fuel >= 100.0 or absf(car.speed) > 2.0:
		return
	for pos in main.stations.values():
		if flat(car.position, pos) < 16.0 and main.missions.money > 0:
			var add := minf(25.0 * delta, 100.0 - car.fuel)
			car.fuel += add
			main.missions.money = maxi(0, main.missions.money - int(add * 40.0))
			refuel_note -= delta
			if refuel_note <= 0.0:
				main.hud.toast("جاري تعبئة البنزين...", 1.2)
				refuel_note = 1.0
			return

func hour_changed(focus: Node3D) -> void:
	var h: int = int(main.hour)
	if h == last_hour:
		return
	last_hour = h
	var target := 9
	if (h >= 7 and h < 9) or (h >= 15 and h < 18):
		target = 14
	elif h >= 23 or h < 5:
		target = 4
	var i := 0
	for c in main.cars:
		if c.ai and not c.police and c != flee:
			if i < target and not c.visible:
				c.visible = true
				c.set_physics_process(true)
				c.place_near(focus.position)
			elif i >= target and c.visible:
				c.visible = false
				c.set_physics_process(false)
				c.position = Vector3(0, -200, 0)
			i += 1
	var closed := h >= 23 or h < 5
	for s in get_tree().get_nodes_in_group("shopsign"):
		s.modulate = Color(0.5, 0.5, 0.55) if closed else Color.WHITE
		s.text = "مغلق" if closed else str(s.get_meta("name"))

func compass(from: Vector3, to: Vector3) -> String:
	var d := to - from
	var ns := "جنوب" if d.z > 0 else "شمال"
	var ew := "شرق" if d.x > 0 else "غرب"
	return (ns if absf(d.z) > absf(d.x) else ew)

func update_events(delta: float, focus: Node3D) -> void:
	if thief:
		thief_t -= delta
		if not is_instance_valid(thief):
			thief = null
		elif thief.down or flat(thief.position, focus.position) < 1.8:
			main.missions.money += 4000
			main.hud.toast("مسكت الحرامي! +4,000 دينار", 3.0)
			main.sfx.win.play()
			thief.flee_from = null
			thief = null
		elif thief_t <= 0.0 or flat(thief.position, focus.position) > 140.0:
			main.hud.toast("الحرامي هرب", 2.5)
			thief.queue_free()
			thief = null
	event_t -= delta
	if event_t > 0.0 or running and type == "race":
		return
	event_t = randf_range(80.0, 140.0)
	for o in event_objs:
		if is_instance_valid(o):
			main.cars.erase(o)
			o.queue_free()
	event_objs = []
	if randf() < 0.5:
		var a := pick(focus.position, 70, 130)
		for k in 2:
			var c: Car = main.spawn_car("hatch", a + Vector3(4 - k * 7, 0, 2 - k * 5), Car.COLORS.pick_random())
			c.rotation.y = 0.8 + k * 1.4
			c.health = 18.0
			event_objs.append(c)
		main.hud.toast("صار حادث قريب منك باتجاه %s" % compass(focus.position, a), 4.0)
	elif not thief:
		var n: Node3D = preload("res://npc.gd").new()
		n.position = focus.position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 22.0
		main.add_child(n)
		n.flee_from = focus
		thief = n
		thief_t = 45.0
		main.hud.toast("حرامي سرق شنطة! اركض وراه", 4.0)

func hud_text(focus: Node3D) -> String:
	if not running:
		return "هسه تتجهز المهمة..."
	var d := int(flat(focus.position, target_pos))
	var s := ""
	match type:
		"deliver":
			s = "%s — %d م — %d ث" % [title, d, int(timer)]
		"taxi":
			s = ("روح لمكان الزبون — %d م" % d) if stage == 0 else ("وصّل الزبون — %d م — %d ث" % [d, int(timer)])
		"race":
			s = "سباق: النقطة %d/%d — %d م — %d ث" % [stage + 1, targets.size(), d, int(timer)]
		"chase":
			s = "الحك السيارة: قريب %d/10 ث — بعيد %d م — %d ث" % [int(prog), d, int(timer)]
	if need_car and not main.car:
		s += "  (اركب سيارة)"
	return s

func tick(delta: float, focus: Node3D) -> void:
	hour_changed(focus)
	var zi: int = main.zone_at(focus.position)
	if zi != last_zone:
		if last_zone >= 0:
			main.hud.toast("وصلت منطقة %s" % main.DISTRICTS[zi][0], 2.5)
		last_zone = zi
	if running:
		update_mission(delta, focus)
	else:
		pause -= delta
		if pause <= 0.0:
			begin()
	update_police(delta, focus)
	update_refuel(delta)
	update_events(delta, focus)
	main.marker.visible = running
	main.marker.position = target_pos + Vector3(0, 7, 0)
	main.hud.mission.text = hud_text(focus)
	main.hud.stars.n = wanted
	main.hud.stars.visible = wanted > 0
	main.hud.stars.queue_redraw()
	var dots := []
	for p in police:
		if is_instance_valid(p):
			dots.append([p.position, Color(0.3, 0.5, 1.0)])
	if thief and is_instance_valid(thief):
		dots.append([thief.position, Color(1, 0.4, 0.2)])
	main.hud.radar.dots = dots
	main.hud.radar.target = target_pos if running else Vector3(focus.position.x, 0, focus.position.z + 9999.0)
	main.hud.set_stats(main.car)
