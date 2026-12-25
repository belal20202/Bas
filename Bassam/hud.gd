extends CanvasLayer

var info: Label
var mission: Label
var radar: Control = preload("res://radar.gd").new()
var look := Vector2.ZERO
var foot := []
var drive := []
var driving := false
var shop: PanelContainer
var money: Label
var main: Node
var stars: Control = preload("res://stars.gd").new()
var toast_label: Label
var toast_tw: Tween
var dialog: PanelContainer
var dialog_name: Label
var dialog_text: Label
var dialog_tw: Tween
var music_panel: PanelContainer
var music_box: VBoxContainer
var use_btn: TouchScreenButton
var pause_panel: PanelContainer
var stats_box: VBoxContainer
var fuel_bar: ProgressBar
var health_bar: ProgressBar
var stick_id := -1
var look_id := -1
var origin := Vector2.ZERO
var base: Panel
var knob: Panel

func _ready() -> void:
	var s = get_viewport().get_visible_rect().size
	radar.position = Vector2(20, 20)
	add_child(radar)
	money = label(Vector2(220, 14))
	money.add_theme_font_size_override("font_size", 38)
	money.add_theme_color_override("font_color", Color.GOLD)
	var plate = StyleBoxFlat.new()
	plate.bg_color = Color(0.05, 0.2, 0.1, 0.85)
	plate.border_color = Color.GOLD
	plate.set_border_width_all(3)
	plate.set_corner_radius_all(16)
	plate.set_content_margin_all(10)
	money.add_theme_stylebox_override("normal", plate)
	info = label(Vector2(220, 100))
	mission = label(Vector2(220, 140))
	base = circle(180, Color(1, 1, 1, 0.15))
	knob = circle(80, Color(1, 1, 1, 0.5))
	place_stick(Vector2(170, s.y - 160), Vector2.ZERO)
	use_btn = button("ركوب", "use", Vector2(s.x - 90, s.y - 210))
	foot = [button("قفز", "jump", Vector2(s.x - 90, s.y - 90))]
	drive = [button("بنزين", "up", Vector2(s.x - 90, s.y - 90)), button("فرامل", "down", Vector2(s.x - 190, s.y - 90)), button("◀", "left", Vector2(80, s.y - 90)), button("▶", "right", Vector2(180, s.y - 90)), button("كاميرا", "cam", Vector2(s.x - 55, 150), 36.0), button("أغاني", "radio", Vector2(s.x - 55, 232), 36.0)]
	button("☰", "menu", Vector2(s.x - 55, 65), 36.0)
	build_shop(s)
	build_extras(s)
	build_pause(s)
	set_driving(false)

func set_use(near: bool) -> void:
	use_btn.visible = near or driving
	use_btn.get_child(0).get_child(0).text = "نزول" if driving else "ركوب"

func toggle_pause() -> void:
	pause_panel.visible = not pause_panel.visible

func set_driving(on: bool) -> void:
	driving = on
	if stats_box:
		stats_box.visible = on
	stick_id = -1
	push(Vector2.ZERO)
	base.visible = not on
	knob.visible = not on
	for b in foot:
		b.visible = not on
	for b in drive:
		b.visible = on

func _input(e: InputEvent) -> void:
	var half = get_viewport().get_visible_rect().size.x / 2
	if shop.visible or (pause_panel and pause_panel.visible) or (music_panel and music_panel.visible):
		return
	if e is InputEventScreenTouch:
		if e.pressed and not driving and e.position.x < half and e.position.y > 220:
			stick_id = e.index
			origin = e.position
			place_stick(origin, Vector2.ZERO)
		elif e.pressed and e.position.x >= half:
			look_id = e.index
		elif not e.pressed and e.index == stick_id:
			stick_id = -1
			push(Vector2.ZERO)
			place_stick(origin, Vector2.ZERO)
		elif not e.pressed and e.index == look_id:
			look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == stick_id:
			var v: Vector2 = (e.position - origin).limit_length(90)
			place_stick(origin, v)
			push(v / 90.0)
		elif e.index == look_id:
			look += e.relative
	elif e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		look += e.relative

func push(v: Vector2) -> void:
	for pair in [["left", -v.x], ["right", v.x], ["up", -v.y], ["down", v.y]]:
		if pair[1] > 0.15:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

func place_stick(at: Vector2, offset: Vector2) -> void:
	base.position = at - base.size / 2
	knob.position = at + offset - knob.size / 2

func circle(d: float, color: Color) -> Panel:
	var p = Panel.new()
	p.size = Vector2(d, d)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st = StyleBoxFlat.new()
	st.bg_color = color
	st.set_corner_radius_all(int(d / 2))
	p.add_theme_stylebox_override("panel", st)
	add_child(p)
	return p

func label(pos: Vector2) -> Label:
	var l = Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(l)
	return l

func button(text: String, action: String, pos: Vector2, r := 42.0) -> TouchScreenButton:
	var b = TouchScreenButton.new()
	var shape = CircleShape2D.new()
	shape.radius = r
	b.shape = shape
	b.action = action
	b.position = pos
	var bg = circle(r * 2.0, Color(0, 0, 0, 0.32))
	bg.reparent(b, false)
	bg.position = Vector2(-r, -r)
	var l = Label.new()
	l.text = text
	l.size = bg.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 21 if r > 40 else 18)
	bg.add_child(l)
	add_child(b)
	return b

func build_shop(s: Vector2) -> void:
	shop = PanelContainer.new()
	shop.position = Vector2(s.x / 2 - 220, 120)
	shop.custom_minimum_size = Vector2(440, 0)
	var list = VBoxContainer.new()
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(440, 430)
	shop.add_child(scroll)
	scroll.add_child(list)
	list.custom_minimum_size.x = 430
	for item in main.ITEMS:
		var b = Button.new()
		b.text = "%s — %d دينار" % [item[0], item[1]]
		b.custom_minimum_size.y = 56
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(main.buy.bind(item))
		list.add_child(b)
	shop.visible = false
	add_child(shop)

func build_extras(s: Vector2) -> void:
	stars.position = Vector2(s.x / 2 - 95, 18)
	stars.size = Vector2(190, 56)
	stars.visible = false
	add_child(stars)
	toast_label = Label.new()
	toast_label.position = Vector2(0, 205)
	toast_label.size = Vector2(s.x, 50)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 36)
	toast_label.add_theme_color_override("font_color", Color("ffe08a"))
	toast_label.add_theme_constant_override("outline_size", 10)
	toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_label.modulate.a = 0.0
	add_child(toast_label)
	dialog = PanelContainer.new()
	dialog.position = Vector2(20, 215)
	dialog.custom_minimum_size = Vector2(430, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.06, 0.1, 0.88)
	st.border_color = Color("ffd98a")
	st.set_border_width_all(2)
	st.set_corner_radius_all(22)
	st.set_content_margin_all(16)
	dialog.add_theme_stylebox_override("panel", st)
	var v := VBoxContainer.new()
	dialog.add_child(v)
	dialog_name = Label.new()
	dialog_name.add_theme_font_size_override("font_size", 26)
	dialog_name.add_theme_color_override("font_color", Color("ffd98a"))
	v.add_child(dialog_name)
	dialog_text = Label.new()
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size.x = 390
	dialog_text.add_theme_font_size_override("font_size", 23)
	v.add_child(dialog_text)
	dialog.visible = false
	add_child(dialog)
	stats_box = VBoxContainer.new()
	stats_box.position = Vector2(s.x / 2 - 130, s.y - 95)
	for pair in [["البنزين", Color("43c46a")], ["حالة السيارة", Color("e8a33a")]]:
		var row := HBoxContainer.new()
		var l := Label.new()
		l.text = pair[0]
		l.custom_minimum_size.x = 110
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		row.add_child(l)
		var b := ProgressBar.new()
		b.custom_minimum_size = Vector2(170, 18)
		b.show_percentage = false
		var fill := StyleBoxFlat.new()
		fill.bg_color = pair[1]
		fill.set_corner_radius_all(8)
		b.add_theme_stylebox_override("fill", fill)
		row.add_child(b)
		stats_box.add_child(row)
		if pair[0] == "البنزين":
			fuel_bar = b
		else:
			health_bar = b
	stats_box.visible = false
	add_child(stats_box)

func toast(text: String, secs := 3.0) -> void:
	toast_label.text = text
	if toast_tw:
		toast_tw.kill()
	toast_label.modulate.a = 1.0
	toast_tw = create_tween()
	toast_tw.tween_interval(secs)
	toast_tw.tween_property(toast_label, "modulate:a", 0.0, 0.6)

func say(who: String, text: String, hold := 2.5) -> void:
	dialog_name.text = who
	dialog_text.text = text
	dialog_text.visible_characters = 0
	dialog.visible = true
	if dialog_tw:
		dialog_tw.kill()
	dialog_tw = create_tween()
	var count := 0
	for w in text.split(" "):
		count += w.length() + 1
		dialog_tw.tween_callback(func():
			dialog_text.visible_characters = count
			main.sfx.tick.play())
		dialog_tw.tween_interval(0.26)
	dialog_tw.tween_interval(hold)
	dialog_tw.tween_callback(func(): dialog.visible = false)

func set_stats(c) -> void:
	if c:
		fuel_bar.value = c.fuel
		health_bar.value = c.health

func toggle_music(sfx) -> void:
	if music_panel == null:
		var s := get_viewport().get_visible_rect().size
		music_panel = PanelContainer.new()
		music_panel.position = Vector2(s.x / 2 - 230, 110)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.04, 0.06, 0.1, 0.93)
		st.border_color = Color("ffd98a")
		st.set_border_width_all(2)
		st.set_corner_radius_all(22)
		st.set_content_margin_all(14)
		music_panel.add_theme_stylebox_override("panel", st)
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(440, 400)
		music_box = VBoxContainer.new()
		music_box.custom_minimum_size.x = 420
		music_box.add_theme_constant_override("separation", 8)
		scroll.add_child(music_box)
		music_panel.add_child(scroll)
		music_panel.visible = false
		add_child(music_panel)
	music_panel.visible = not music_panel.visible
	if music_panel.visible:
		refresh_music(sfx)

func refresh_music(sfx) -> void:
	for c in music_box.get_children():
		c.queue_free()
	var title := Label.new()
	title.text = "اختر أغنية (تشتغل وانت بالسيارة)"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("ffd98a"))
	music_box.add_child(title)
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = sfx.music_volume
	vol.custom_minimum_size.y = 34
	vol.value_changed.connect(func(x): sfx.set_music_volume(x))
	var vl := Label.new()
	vl.text = "صوت الأغنية"
	vl.add_theme_font_size_override("font_size", 22)
	music_box.add_child(vl)
	music_box.add_child(vol)
	var names: Array = sfx.track_names()
	for i in names.size():
		var b := Button.new()
		b.text = names[i] + ("   (شغّالة)" if sfx.music_current == i else "")
		b.custom_minimum_size.y = 54
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func():
			if sfx.music_current == i:
				sfx.stop_music()
			else:
				sfx.play_track(i)
			refresh_music(sfx))
		music_box.add_child(b)
	var off := Button.new()
	off.text = "طفّي الأغاني"
	off.custom_minimum_size.y = 54
	off.add_theme_font_size_override("font_size", 24)
	off.pressed.connect(func():
		sfx.stop_music()
		refresh_music(sfx))
	music_box.add_child(off)
	var close := Button.new()
	close.text = "سكّر"
	close.custom_minimum_size.y = 54
	close.add_theme_font_size_override("font_size", 24)
	close.pressed.connect(func(): music_panel.visible = false)
	music_box.add_child(close)

func panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.06, 0.1, 0.93)
	st.border_color = Color("ffd98a")
	st.set_border_width_all(2)
	st.set_corner_radius_all(22)
	st.set_content_margin_all(14)
	return st

func build_pause(s: Vector2) -> void:
	pause_panel = PanelContainer.new()
	pause_panel.position = Vector2(s.x / 2 - 170, 150)
	pause_panel.custom_minimum_size = Vector2(340, 0)
	pause_panel.add_theme_stylebox_override("panel", panel_style())
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pause_panel.add_child(v)
	for item in [["السوق", func(): pause_panel.visible = false; shop.visible = true], ["القائمة الرئيسية", func(): main.go_menu()], ["كمّل اللعب", func(): pause_panel.visible = false]]:
		var b := Button.new()
		b.text = item[0]
		b.custom_minimum_size.y = 58
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(item[1])
		v.add_child(b)
	pause_panel.visible = false
	add_child(pause_panel)
