extends Node3D

var cam := Camera3D.new()
var car
var letters := []
var t := 0.0
var ui := CanvasLayer.new()
var column := VBoxContainer.new()
var settings_panel := PanelContainer.new()
var fade := ColorRect.new()
var font = load("res://assets/fonts/bold.tres")

func _ready() -> void:
	Settings.apply_volume()
	build_scene()
	add_child(ui)
	build_title()
	build_buttons()
	build_settings()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 1.0)

func build_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("1b2a52")
	sky.sky_horizon_color = Color("f2a55c")
	sky.ground_horizon_color = Color("f2a55c")
	sky.ground_bottom_color = Color("3a2a22")
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("f2a55c")
	env.fog_density = 0.012
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7a6a8a")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-12, 70, 0)
	sun.light_color = Color("ffb36b")
	sun.light_energy = 1.4
	sun.shadow_enabled = Settings.shadows()
	add_child(sun)
	Util.surface(self, Vector2(120, 240), Vector3(0, 0.0, 0), "pave", Vector2(12, 24))
	Util.surface(self, Vector2(10, 240), Vector3(0, 0.02, 0), "road", Vector2(1, 24))
	var styles := ["brick", "shanasheel", "plaster", "modern"]
	for i in 9:
		for side in [-1, 1]:
			var z: float = -48.0 + i * 12.0
			City.building(self, Vector3(side * 13.0, 0, z), styles[(i + (side + 1) / 2) % 4], 2 + (i * 3 + side + 2) % 3)
			City.palm(self, Vector3(side * 7.0, 0, z + 6.0))
	car = Car.new()
	car.kind = "ferrari"
	car.color = Color("c01018")
	car.night = true
	car.position = Vector3(1.8, 0, 0)
	add_child(car)
	cam.fov = 55.0
	add_child(cam)
	cam.current = true

func build_title() -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	row.position = Vector2(-380, 40)
	row.add_theme_constant_override("separation", 6)
	ui.add_child(row)
	var i := 0
	for ch in "BASSAM":
		var l := Label.new()
		l.text = ch
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 170)
		l.add_theme_constant_override("outline_size", 22)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
		l.add_theme_constant_override("shadow_offset_y", 8)
		l.modulate.a = 0.0
		l.pivot_offset = Vector2(60, 100)
		row.add_child(l)
		letters.append(l)
		var tw := create_tween()
		tw.tween_interval(0.4 + i * 0.12)
		tw.tween_property(l, "modulate:a", 1.0, 0.2)
		l.position.y = -260
		i += 1
	await get_tree().process_frame
	for k in letters.size():
		var l: Label = letters[k]
		l.position.y = -260
		var tw := create_tween()
		tw.tween_interval(0.4 + k * 0.12)
		tw.tween_property(l, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var tag := Label.new()
	tag.text = "مغامرات بغداد"
	tag.add_theme_font_override("font", font)
	tag.add_theme_font_size_override("font_size", 42)
	tag.add_theme_color_override("font_color", Color("ffd98a"))
	tag.add_theme_constant_override("outline_size", 12)
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	tag.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tag.position = Vector2(-95, 290)
	tag.modulate.a = 0.0
	ui.add_child(tag)
	create_tween().tween_property(tag, "modulate:a", 1.0, 1.2).set_delay(1.6)

func style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(30)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 5)
	return s

func make_button(text: String, action: Callable, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(460, 66)
	b.pivot_offset = Vector2(230, 33)
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 34)
	var base := Color("e0a83a") if primary else Color(0.05, 0.07, 0.12, 0.72)
	b.add_theme_stylebox_override("normal", style(base, Color("ffd98a")))
	b.add_theme_stylebox_override("hover", style(Color("ffd98a"), Color.WHITE))
	b.add_theme_stylebox_override("pressed", style(Color("b9822a"), Color.WHITE))
	b.add_theme_color_override("font_color", Color("1a1204") if primary else Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color("1a1204"))
	b.mouse_entered.connect(func(): create_tween().tween_property(b, "scale", Vector2(1.06, 1.06), 0.12))
	b.mouse_exited.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.pressed.connect(action)
	return b

func build_buttons() -> void:
	column.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	column.position = Vector2(-230, -320)
	column.add_theme_constant_override("separation", 12)
	ui.add_child(column)
	if FileAccess.file_exists("user://save.cfg"):
		column.add_child(make_button("متابعة", start.bind(false), true))
		column.add_child(make_button("لعبة جديدة", start.bind(true)))
	else:
		column.add_child(make_button("ابدأ اللعب", start.bind(true), true))
	column.add_child(make_button("الإعدادات", func(): settings_panel.visible = true))
	column.add_child(make_button("خروج", func(): get_tree().quit()))
	var i := 0
	for b in column.get_children():
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.5).set_delay(1.8 + i * 0.15)
		i += 1

func build_settings() -> void:
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.position = Vector2(-250, -170)
	settings_panel.custom_minimum_size = Vector2(500, 0)
	settings_panel.add_theme_stylebox_override("panel", style(Color(0.05, 0.07, 0.12, 0.94), Color("ffd98a")))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	settings_panel.add_child(v)
	var title := Label.new()
	title.text = "الإعدادات"
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var vol := Label.new()
	vol.text = "مستوى الصوت"
	vol.add_theme_font_size_override("font_size", 28)
	v.add_child(vol)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = Settings.get_value("volume", 0.8)
	slider.custom_minimum_size.y = 36
	slider.value_changed.connect(func(x):
		Settings.set_value("volume", x)
		Settings.apply_volume())
	v.add_child(slider)
	var sh := CheckButton.new()
	sh.text = "الظلال (أجمل لكن أثقل)"
	sh.add_theme_font_size_override("font_size", 28)
	sh.button_pressed = Settings.shadows()
	sh.toggled.connect(func(x): Settings.set_value("shadows", x))
	v.add_child(sh)
	v.add_child(make_button("رجوع", func(): settings_panel.visible = false, true))
	settings_panel.visible = false
	ui.add_child(settings_panel)

func start(fresh: bool) -> void:
	if fresh and FileAccess.file_exists("user://save.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.cfg"))
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://main.tscn"))

func _process(delta: float) -> void:
	t += delta
	var a := t * 0.16 + 0.6
	cam.position = Vector3(1.8 + sin(a) * 8.5, 1.9 + sin(t * 0.3) * 0.3, cos(a) * 8.5)
	cam.look_at(Vector3(1.8, 1.0, 0))
	cam.h_offset = 4.2
	for i in letters.size():
		var l: Label = letters[i]
		var w := 0.5 + 0.5 * sin(t * 2.2 - i * 0.55)
		l.modulate = Color(1, 1, 1, l.modulate.a).lerp(Color(1, 0.82, 0.35, l.modulate.a), w * 0.85)
		l.scale = Vector2.ONE * (1.0 + 0.04 * w)
