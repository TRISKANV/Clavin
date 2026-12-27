extends CanvasLayer
# Interfaz táctil: joystick, botón de golpe, minimapa, objetivos, tienda y estado.

signal start_pressed
signal shop_pressed
signal shop_closed
signal shop_buy(id: String)
signal toggle_sound
signal toggle_vibrate
signal toggle_music
signal cycle_sens
signal toggle_quality
signal toggle_auto
signal toggle_battery
signal toggle_diag
signal cycle_ui
signal plant_pressed
signal settings_pressed
signal settings_closed

const HIT_R: float = 95.0
const JOY_R_DIAM: float = 190.0
const MM_SIZE: float = 200.0

var ui: Control
var credits_label: Label
var rate_label: Label
var field_label: Label
var field_bar: ProgressBar
var boost_label: Label
var combo_label: Label
var event_label: Label
var objective_label: Label
var objective_bar: ProgressBar
var hint_label: Label
var diag_label: Label
var plant_btn: Button
var flash_label: Label
var shop_btn: Button
var joy_base: Panel
var joy_stick: Panel
var hit_btn: Panel
var crosshair: ColorRect
var mm: Control
var menu: Control
var menu_info: Label
var shop: Control
var shop_list: VBoxContainer
var shop_info: Label
var settings: Control
var gear_btn: Button
var cat_btns: Array = []
var cat_pages: Array = []
var cur_cat: int = 0
var btn_sound: Button
var btn_vibrate: Button
var btn_music: Button
var btn_sens: Button
var btn_quality: Button
var btn_auto: Button
var btn_battery: Button
var btn_diag: Button
var btn_ui: Button
var _flash_tween: Tween
var _joy_active: bool = false
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_pos: Vector2 = Vector2.ZERO
var _hit_down: bool = false
var sm_l: float = 0.0
var sm_t: float = 0.0
var sm_r: float = 0.0
var sm_b: float = 0.0

# minimapa
var mm_cells: PackedByteArray = PackedByteArray()
var mm_n: int = 24
var mm_extent: float = 46.0
var mm_player: Vector2 = Vector2.ZERO
var mm_yaw: float = 0.0
var mm_machines: PackedVector2Array = PackedVector2Array()
var mm_col: Vector2 = Vector2.ZERO
var mm_has_col: bool = false

func _ready() -> void:
	layer = 10
	_build_vignette()
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(ui, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	add_child(ui)
	_build_status()
	_build_minimap()
	_build_touch()
	_build_menu()
	_build_shop()
	_build_settings()

func _place(c: Control, preset: Control.LayoutPreset, l: float, t: float, r: float, b: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b

func _label(text: String, font_size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _button(text: String, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	return b

func _circle(diameter: float, color: Color) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(diameter / 2.0))
	sb.border_color = Color(1, 1, 1, 0.55)
	sb.set_border_width_all(4)
	p.add_theme_stylebox_override("panel", sb)
	p.size = Vector2(diameter, diameter)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _build_vignette() -> void:
	var v := ColorRect.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 uv = UV - 0.5;\n\tfloat v = smoothstep(0.4, 1.0, length(uv * vec2(1.2, 1.0)));\n\tCOLOR = vec4(0.0, 0.0, 0.0, v * 0.35);\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	v.material = m
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(v, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	add_child(v)

func _build_status() -> void:
	credits_label = _label("Créditos: 0", 44, Color(1.0, 0.85, 0.3))
	credits_label.position = Vector2(24, 12)
	ui.add_child(credits_label)
	rate_label = _label("", 26, Color(0.8, 1.0, 0.8))
	rate_label.position = Vector2(24, 66)
	ui.add_child(rate_label)
	field_label = _label("Campo 1: 0%", 26)
	field_label.position = Vector2(24, 100)
	ui.add_child(field_label)
	field_bar = ProgressBar.new()
	field_bar.max_value = 100.0
	field_bar.show_percentage = false
	field_bar.position = Vector2(24, 138)
	field_bar.size = Vector2(300, 14)
	field_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(field_bar)
	boost_label = _label("", 22, Color(0.7, 0.9, 1.0))
	boost_label.position = Vector2(24, 158)
	ui.add_child(boost_label)
	combo_label = _label("", 30, Color(1.0, 0.6, 0.2))
	combo_label.position = Vector2(24, 188)
	ui.add_child(combo_label)

	event_label = _label("", 26, Color(1.0, 0.95, 0.7))
	_place(event_label, Control.PRESET_CENTER_TOP, -300, 10, 300, 48)
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(event_label)

	objective_label = _label("", 24, Color(0.75, 1.0, 0.8))
	_place(objective_label, Control.PRESET_CENTER_TOP, -300, 50, 300, 84)
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(objective_label)
	objective_bar = ProgressBar.new()
	objective_bar.max_value = 1.0
	objective_bar.show_percentage = false
	objective_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(objective_bar, Control.PRESET_CENTER_TOP, -130, 88, 130, 98)
	ui.add_child(objective_bar)

	diag_label = _label("", 20, Color(1.0, 1.0, 0.6))
	_place(diag_label, Control.PRESET_CENTER_TOP, -380, 104, 380, 132)
	diag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	diag_label.visible = false
	ui.add_child(diag_label)

	plant_btn = _button("🌱 PLANTAR", 32)
	plant_btn.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	_place(plant_btn, Control.PRESET_CENTER_TOP, -140, 138, 140, 186)
	plant_btn.pressed.connect(func(): plant_pressed.emit())
	plant_btn.visible = false
	ui.add_child(plant_btn)

	hint_label = _label("", 28, Color(1.0, 1.0, 1.0))
	_place(hint_label, Control.PRESET_CENTER_BOTTOM, -520, -250, 520, -190)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.add_child(hint_label)

	shop_btn = _button("TIENDA", 30)
	_place(shop_btn, Control.PRESET_TOP_RIGHT, -210, 16, -20, 80)
	shop_btn.pressed.connect(func(): shop_pressed.emit())
	ui.add_child(shop_btn)

	gear_btn = _button("⚙", 30)
	_place(gear_btn, Control.PRESET_TOP_RIGHT, -266, 16, -220, 80)
	gear_btn.pressed.connect(func(): settings_pressed.emit())
	ui.add_child(gear_btn)

	crosshair = ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.8)
	crosshair.size = Vector2(6, 6)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)

	flash_label = _label("", 52)
	_place(flash_label, Control.PRESET_CENTER_TOP, -520, 200, 520, 280)
	flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_label.pivot_offset = Vector2(520, 40)
	flash_label.modulate.a = 0.0
	add_child(flash_label)

func _build_minimap() -> void:
	mm = Control.new()
	_place(mm, Control.PRESET_TOP_RIGHT, -220, 96, -20, 296)
	mm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm.draw.connect(_draw_minimap)
	ui.add_child(mm)

func _to_map(world: Vector2) -> Vector2:
	var c := Vector2(MM_SIZE * 0.5, MM_SIZE * 0.5)
	return c + world * ((MM_SIZE * 0.5 - 4.0) / mm_extent)

func _draw_minimap() -> void:
	var c := Vector2(MM_SIZE * 0.5, MM_SIZE * 0.5)
	mm.draw_circle(c, MM_SIZE * 0.5, Color(0, 0, 0, 0.5))
	var cell: float = MM_SIZE / float(mm_n)
	if mm_cells.size() == mm_n * mm_n:
		for gy in mm_n:
			for gx in mm_n:
				var v: int = mm_cells[gy * mm_n + gx]
				if v > 0:
					var p := Vector2(float(gx) * cell, float(gy) * cell)
					if (p + Vector2(cell, cell) * 0.5 - c).length() <= MM_SIZE * 0.5 - 3.0:
						mm.draw_rect(Rect2(p, Vector2(cell, cell)), Color(0.75, 0.5, 0.25, 0.15 + float(v) / 255.0 * 0.7))
	for i in mm_machines.size():
		mm.draw_circle(_to_map(mm_machines[i]), 3.0, Color(1.0, 0.6, 0.1, 1.0))
	if mm_has_col:
		mm.draw_circle(_to_map(mm_col), 5.0, Color(0.8, 0.3, 1.0, 1.0))
	var pp: Vector2 = _to_map(mm_player)
	var f := Vector2(-sin(mm_yaw), -cos(mm_yaw))
	var perp := Vector2(-f.y, f.x)
	mm.draw_colored_polygon(PackedVector2Array([pp + f * 9.0, pp - f * 5.0 + perp * 5.0, pp - f * 5.0 - perp * 5.0]), Color(1, 1, 1, 1))
	mm.draw_arc(c, MM_SIZE * 0.5 - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.6), 2.0)

func _build_touch() -> void:
	joy_base = _circle(JOY_R_DIAM, Color(0, 0, 0, 0.25))
	add_child(joy_base)
	joy_stick = _circle(80.0, Color(1, 1, 1, 0.35))
	add_child(joy_stick)
	hit_btn = _circle(HIT_R * 2.0, Color(0.9, 0.35, 0.15, 0.55))
	var l := _label("GOLPE", 34)
	l.position = Vector2(34, 74)
	hit_btn.add_child(l)
	add_child(hit_btn)

func _overlay_bg() -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.72)
	_place(bg, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	return bg

func _build_menu() -> void:
	menu = Control.new()
	_place(menu, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(_overlay_bg())
	var vb := VBoxContainer.new()
	_place(vb, Control.PRESET_FULL_RECT, 60, 40, -60, -40)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 22)
	menu.add_child(vb)
	var title := _label("CAMPO DE CLAVOS", 84, Color(1.0, 0.8, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	menu_info = _label("", 28)
	menu_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_info.custom_minimum_size = Vector2(700, 0)
	vb.add_child(menu_info)
	var play := _button("JUGAR", 40)
	play.custom_minimum_size = Vector2(280, 76)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func(): start_pressed.emit())
	vb.add_child(play)
	add_child(menu)

func _box_style(selected: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1) if selected else Color(0, 0, 0)
	sb.border_color = Color(1, 1, 1)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _style_box_button(b: Button, selected: bool) -> void:
	var fc: Color = Color(0, 0, 0) if selected else Color(1, 1, 1)
	b.add_theme_stylebox_override("normal", _box_style(selected))
	b.add_theme_stylebox_override("hover", _box_style(selected))
	b.add_theme_stylebox_override("pressed", _box_style(true))
	b.add_theme_stylebox_override("focus", _box_style(selected))
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fc)
	b.add_theme_color_override("font_pressed_color", Color(0, 0, 0))
	b.add_theme_color_override("font_focus_color", fc)

func _setting_row(parent: Control, label_text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var lab := _label(label_text, 24)
	lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lab)
	row.add_child(control)
	parent.add_child(row)

func _section_header(parent: Control, text: String) -> void:
	var l := _label("-- %s --" % text, 26, Color(1, 1, 1))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	parent.add_child(l)
	var sep := HSeparator.new()
	sep.add_theme_color_override("separator", Color(1, 1, 1, 0.4))
	parent.add_child(sep)

func _select_category(i: int) -> void:
	cur_cat = i
	for k in cat_btns.size():
		_style_box_button(cat_btns[k], k == i)
		cat_pages[k].visible = k == i

func _build_settings() -> void:
	settings = Control.new()
	_place(settings, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	settings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.92)
	_place(bg, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	settings.add_child(bg)

	var root := HBoxContainer.new()
	_place(root, Control.PRESET_FULL_RECT, 50, 40, -50, -40)
	root.add_theme_constant_override("separation", 30)
	settings.add_child(root)

	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(240, 0)
	side.add_theme_constant_override("separation", 10)
	root.add_child(side)
	var side_title := _label("-- AJUSTES --", 32, Color(1, 1, 1))
	side.add_child(side_title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 10)
	side.add_child(spacer)

	var cats: Array = ["GENERAL", "CONTROLES", "GRÁFICOS", "SONIDO"]
	for i in cats.size():
		var b := _button(str(cats[i]), 24)
		b.custom_minimum_size = Vector2(0, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx: int = i
		b.pressed.connect(func(): _select_category(idx))
		side.add_child(b)
		cat_btns.append(b)

	var back_spacer := Control.new()
	back_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(back_spacer)
	var back := _button("VOLVER", 26)
	back.custom_minimum_size = Vector2(0, 60)
	back.pressed.connect(func(): settings_closed.emit())
	_style_box_button(back, false)
	side.add_child(back)

	var content := Control.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(content)

	# -- GENERAL --
	var pg0 := VBoxContainer.new()
	_place(pg0, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	pg0.add_theme_constant_override("separation", 18)
	content.add_child(pg0)
	_section_header(pg0, "JUEGO")
	btn_auto = _button("NO", 22)
	btn_auto.custom_minimum_size = Vector2(90, 48)
	btn_auto.pressed.connect(func(): toggle_auto.emit())
	_setting_row(pg0, "Golpe automático", btn_auto)
	btn_battery = _button("NO", 22)
	btn_battery.custom_minimum_size = Vector2(90, 48)
	btn_battery.pressed.connect(func(): toggle_battery.emit())
	_setting_row(pg0, "Ahorro de batería", btn_battery)
	btn_diag = _button("NO", 22)
	btn_diag.custom_minimum_size = Vector2(90, 48)
	btn_diag.pressed.connect(func(): toggle_diag.emit())
	_setting_row(pg0, "Diagnóstico en pantalla", btn_diag)
	btn_ui = _button("normal", 22)
	btn_ui.custom_minimum_size = Vector2(170, 48)
	btn_ui.pressed.connect(func(): cycle_ui.emit())
	_setting_row(pg0, "Tamaño de interfaz", btn_ui)
	cat_pages.append(pg0)

	# -- CONTROLES --
	var pg1 := VBoxContainer.new()
	_place(pg1, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	pg1.add_theme_constant_override("separation", 18)
	content.add_child(pg1)
	_section_header(pg1, "CÁMARA")
	btn_sens = _button("media", 22)
	btn_sens.custom_minimum_size = Vector2(170, 48)
	btn_sens.pressed.connect(func(): cycle_sens.emit())
	_setting_row(pg1, "Sensibilidad", btn_sens)
	cat_pages.append(pg1)

	# -- GRAFICOS --
	var pg2 := VBoxContainer.new()
	_place(pg2, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	pg2.add_theme_constant_override("separation", 18)
	content.add_child(pg2)
	_section_header(pg2, "CALIDAD")
	btn_quality = _button("automáticos", 22)
	btn_quality.custom_minimum_size = Vector2(220, 48)
	btn_quality.pressed.connect(func(): toggle_quality.emit())
	_setting_row(pg2, "Gráficos", btn_quality)
	cat_pages.append(pg2)

	# -- SONIDO --
	var pg3 := VBoxContainer.new()
	_place(pg3, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	pg3.add_theme_constant_override("separation", 18)
	content.add_child(pg3)
	_section_header(pg3, "AUDIO")
	btn_sound = _button("SI", 22)
	btn_sound.custom_minimum_size = Vector2(90, 48)
	btn_sound.pressed.connect(func(): toggle_sound.emit())
	_setting_row(pg3, "Sonido", btn_sound)
	btn_vibrate = _button("SI", 22)
	btn_vibrate.custom_minimum_size = Vector2(90, 48)
	btn_vibrate.pressed.connect(func(): toggle_vibrate.emit())
	_setting_row(pg3, "Vibración", btn_vibrate)
	btn_music = _button("SI", 22)
	btn_music.custom_minimum_size = Vector2(90, 48)
	btn_music.pressed.connect(func(): toggle_music.emit())
	_setting_row(pg3, "Música", btn_music)
	cat_pages.append(pg3)

	for b2 in [btn_auto, btn_battery, btn_diag, btn_ui, btn_sens, btn_quality, btn_sound, btn_vibrate, btn_music]:
		_style_box_button(b2, false)

	add_child(settings)
	settings.visible = false
	_select_category(0)

func open_settings() -> void:
	settings.visible = true

func close_settings() -> void:
	settings.visible = false

func _build_shop() -> void:
	shop = Control.new()
	_place(shop, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	shop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shop_bg := ColorRect.new()
	shop_bg.color = Color(0, 0, 0, 0.92)
	_place(shop_bg, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	shop_bg.mouse_filter = Control.MOUSE_FILTER_STOP
	shop.add_child(shop_bg)
	var sc := ScrollContainer.new()
	_place(sc, Control.PRESET_FULL_RECT, 40, 20, -40, -20)
	shop.add_child(sc)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	sc.add_child(vb)
	var title := _label("-- TIENDA --", 50, Color(1, 1, 1))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var title_sep := HSeparator.new()
	title_sep.add_theme_color_override("separator", Color(1, 1, 1, 0.4))
	vb.add_child(title_sep)
	shop_list = VBoxContainer.new()
	shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_list.add_theme_constant_override("separation", 10)
	vb.add_child(shop_list)
	shop_info = _label("", 24, Color(1, 1, 1))
	shop_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_info.custom_minimum_size = Vector2(300, 0)
	vb.add_child(shop_info)
	var close := _button("VOLVER", 34)
	close.custom_minimum_size = Vector2(0, 68)
	close.pressed.connect(func(): shop_closed.emit())
	_style_box_button(close, false)
	vb.add_child(close)
	add_child(shop)
	shop.visible = false

# ---------- layout por cuadro ----------

func apply_safe_area(l: float, t: float, r: float, b: float) -> void:
	sm_l = l
	sm_t = t
	sm_r = r
	sm_b = b
	ui.offset_left = l
	ui.offset_top = t
	ui.offset_right = -r
	ui.offset_bottom = -b

func hit_center() -> Vector2:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(vp.x - 150.0 - sm_r, vp.y - 160.0 - sm_b)

func hit_radius() -> float:
	return HIT_R

func is_over_ui(pos: Vector2) -> bool:
	return shop_btn.get_global_rect().has_point(pos)

func _process(_delta: float) -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	hit_btn.position = hit_center() - hit_btn.size * 0.5
	if _hit_down:
		hit_btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
		hit_btn.scale = Vector2(0.94, 0.94)
		hit_btn.pivot_offset = hit_btn.size * 0.5
	else:
		hit_btn.modulate = Color(1.0, 1.0, 1.0, 0.85)
		hit_btn.scale = Vector2.ONE
	if _joy_active:
		joy_base.position = _joy_origin - joy_base.size * 0.5
		joy_stick.position = _joy_pos - joy_stick.size * 0.5
		joy_base.modulate.a = 1.0
		joy_stick.modulate.a = 1.0
	else:
		var c := Vector2(190.0 + sm_l, vp.y - 170.0 - sm_b)
		joy_base.position = c - joy_base.size * 0.5
		joy_stick.position = c - joy_stick.size * 0.5
		joy_base.modulate.a = 0.5
		joy_stick.modulate.a = 0.5
	crosshair.position = vp * 0.5 - crosshair.size * 0.5

# ---------- API ----------

func set_joystick(active: bool, origin: Vector2, pos: Vector2) -> void:
	_joy_active = active
	_joy_origin = origin
	_joy_pos = pos

func set_hit_pressed(down: bool) -> void:
	_hit_down = down

func set_plant_label(text: String) -> void:
	plant_btn.text = text

func set_plant_visible(on: bool) -> void:
	plant_btn.visible = on

func set_touch_visible(on: bool) -> void:
	joy_base.visible = on
	joy_stick.visible = on
	hit_btn.visible = on
	crosshair.visible = on
	shop_btn.visible = on
	gear_btn.visible = on
	mm.visible = on
	objective_label.visible = on
	objective_bar.visible = on
	hint_label.visible = on
	if not on:
		plant_btn.visible = false

func set_status(credits_text: String, rate_text: String, field_text: String, field_pct: float, boost_text: String, combo_text: String, event_text: String) -> void:
	credits_label.text = credits_text
	rate_label.text = rate_text
	field_label.text = field_text
	field_bar.value = field_pct
	boost_label.text = boost_text
	combo_label.text = combo_text
	event_label.text = event_text

func set_objective(text: String, frac: float) -> void:
	objective_label.text = text
	objective_bar.value = frac
	objective_bar.visible = text != ""

func set_hint(text: String) -> void:
	hint_label.text = text

func set_diag_visible(on: bool) -> void:
	diag_label.visible = on

func set_diag(text: String) -> void:
	diag_label.text = text

func set_minimap_cells(cells: PackedByteArray, n: int, extent: float) -> void:
	mm_cells = cells
	mm_n = n
	mm_extent = extent
	mm.queue_redraw()

func set_minimap_dynamic(player_pos: Vector2, yaw: float, machines: PackedVector2Array, col_pos: Vector2, has_col: bool) -> void:
	mm_player = player_pos
	mm_yaw = yaw
	mm_machines = machines
	mm_col = col_pos
	mm_has_col = has_col
	mm.queue_redraw()

func set_toggle_labels(sound_on: bool, vibrate_on: bool, music_on: bool, sens_name: String, quality_text: String) -> void:
	btn_sound.text = "Sonido: SI" if sound_on else "Sonido: NO"
	btn_vibrate.text = "Vibración: SI" if vibrate_on else "Vibración: NO"
	btn_music.text = "Música: SI" if music_on else "Música: NO"
	btn_sens.text = "Sensibilidad de cámara: %s" % sens_name
	btn_quality.text = "Gráficos: %s" % quality_text

func set_toggle2(auto_on: bool, battery_on: bool, diag_on: bool, ui_name: String) -> void:
	btn_auto.text = "Golpe automático: SI" if auto_on else "Golpe automático: NO"
	btn_battery.text = "Ahorro de batería: SI" if battery_on else "Ahorro de batería: NO"
	btn_diag.text = "Diagnóstico en pantalla: SI" if diag_on else "Diagnóstico en pantalla: NO"
	btn_ui.text = "Tamaño de interfaz: %s" % ui_name

func flash_text(text: String, color: Color, font_size: int = 52) -> void:
	flash_label.text = text
	flash_label.add_theme_font_size_override("font_size", font_size)
	flash_label.add_theme_color_override("font_color", color)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	flash_label.modulate.a = 1.0
	flash_label.scale = Vector2(1.3, 1.3)
	_flash_tween = create_tween()
	_flash_tween.tween_property(flash_label, "scale", Vector2.ONE, 0.15)
	_flash_tween.tween_property(flash_label, "modulate:a", 0.0, 0.6).set_delay(1.4)

func popup_text(text: String, color: Color, font_size: int = 32) -> void:
	var l := _label(text, font_size, color)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	l.position = Vector2(vp.x * 0.5 + randf_range(-90.0, 90.0), vp.y * 0.42 + randf_range(-30.0, 30.0))
	add_child(l)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - 90.0, 0.8)
	t.tween_property(l, "modulate:a", 0.0, 0.8)
	t.chain().tween_callback(l.queue_free)

func show_menu(info: String) -> void:
	menu_info.text = info
	menu.visible = true
	set_touch_visible(false)

func hide_menu() -> void:
	menu.visible = false
	set_touch_visible(true)

func open_shop(items: Array, info: String) -> void:
	refresh_shop(items, info)
	shop.visible = true

func refresh_shop(items: Array, info: String) -> void:
	shop_info.text = info
	for c in shop_list.get_children():
		c.queue_free()
	for it in items:
		var item_id: String = str(it["id"])
		var b := _button(str(it["text"]), 26)
		b.custom_minimum_size = Vector2(0, 64)
		b.disabled = not bool(it["enabled"])
		b.pressed.connect(func(): shop_buy.emit(item_id))
		_style_box_button(b, false)
		if not bool(it["enabled"]):
			b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
			var dis := _box_style(false)
			dis.border_color = Color(1, 1, 1, 0.35)
			b.add_theme_stylebox_override("disabled", dis)
		shop_list.add_child(b)

func close_shop() -> void:
	shop.visible = false
