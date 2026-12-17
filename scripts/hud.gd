extends CanvasLayer
# Interfaz táctil: joystick, botón de golpe, tienda y estado.

signal start_pressed
signal shop_pressed
signal shop_closed
signal shop_buy(id: String)
signal toggle_sound
signal toggle_vibrate

const HIT_R: float = 95.0

var credits_label: Label
var rate_label: Label
var field_label: Label
var field_bar: ProgressBar
var boost_label: Label
var flash_label: Label
var shop_btn: Button
var joy_base: Panel
var joy_stick: Panel
var hit_btn: Panel
var crosshair: ColorRect
var menu: Control
var menu_info: Label
var shop: Control
var shop_list: VBoxContainer
var shop_info: Label
var btn_sound: Button
var btn_vibrate: Button
var _flash_tween: Tween
var _joy_active: bool = false
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_pos: Vector2 = Vector2.ZERO
var _hit_down: bool = false

func _ready() -> void:
	layer = 10
	_build_vignette()
	_build_status()
	_build_touch()
	_build_menu()
	_build_shop()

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
	add_child(credits_label)
	rate_label = _label("", 26, Color(0.8, 1.0, 0.8))
	rate_label.position = Vector2(24, 66)
	add_child(rate_label)
	field_label = _label("Campo 1: 0%", 26)
	field_label.position = Vector2(24, 100)
	add_child(field_label)
	field_bar = ProgressBar.new()
	field_bar.max_value = 100.0
	field_bar.show_percentage = false
	field_bar.position = Vector2(24, 138)
	field_bar.size = Vector2(300, 14)
	field_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(field_bar)
	boost_label = _label("", 24, Color(0.7, 0.9, 1.0))
	boost_label.position = Vector2(24, 158)
	add_child(boost_label)

	shop_btn = _button("TIENDA", 30)
	_place(shop_btn, Control.PRESET_TOP_RIGHT, -210, 16, -20, 80)
	shop_btn.pressed.connect(func(): shop_pressed.emit())
	add_child(shop_btn)

	crosshair = ColorRect.new()
	crosshair.color = Color(1, 1, 1, 0.8)
	crosshair.size = Vector2(6, 6)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)

	flash_label = _label("", 52)
	_place(flash_label, Control.PRESET_CENTER_TOP, -500, 200, 500, 280)
	flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_label.pivot_offset = Vector2(500, 40)
	flash_label.modulate.a = 0.0
	add_child(flash_label)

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

const JOY_R_DIAM: float = 190.0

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
	_place(vb, Control.PRESET_CENTER, -450, -240, 450, 240)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 22)
	menu.add_child(vb)
	var title := _label("CAMPO DE CLAVOS", 84, Color(1.0, 0.8, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	menu_info = _label("", 28)
	menu_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(menu_info)
	var play := _button("JUGAR", 40)
	play.custom_minimum_size = Vector2(280, 76)
	play.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play.pressed.connect(func(): start_pressed.emit())
	vb.add_child(play)
	add_child(menu)

func _build_shop() -> void:
	shop = Control.new()
	_place(shop, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	shop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop.add_child(_overlay_bg())
	var sc := ScrollContainer.new()
	_place(sc, Control.PRESET_CENTER, -480, -330, 480, 330)
	shop.add_child(sc)
	var vb := VBoxContainer.new()
	vb.custom_minimum_size = Vector2(920, 0)
	vb.add_theme_constant_override("separation", 12)
	sc.add_child(vb)
	var title := _label("TIENDA", 54, Color(1.0, 0.85, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	shop_list = VBoxContainer.new()
	shop_list.add_theme_constant_override("separation", 10)
	vb.add_child(shop_list)
	shop_info = _label("", 24)
	shop_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shop_info.custom_minimum_size = Vector2(900, 0)
	vb.add_child(shop_info)
	btn_sound = _button("Sonido: SI", 26)
	btn_sound.custom_minimum_size = Vector2(0, 56)
	btn_sound.pressed.connect(func(): toggle_sound.emit())
	vb.add_child(btn_sound)
	btn_vibrate = _button("Vibración: SI", 26)
	btn_vibrate.custom_minimum_size = Vector2(0, 56)
	btn_vibrate.pressed.connect(func(): toggle_vibrate.emit())
	vb.add_child(btn_vibrate)
	var close := _button("CERRAR", 34)
	close.custom_minimum_size = Vector2(0, 68)
	close.pressed.connect(func(): shop_closed.emit())
	vb.add_child(close)
	add_child(shop)
	shop.visible = false

# ---------- layout por cuadro ----------

func hit_center() -> Vector2:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(vp.x - 150.0, vp.y - 160.0)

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
		var c := Vector2(190.0, vp.y - 170.0)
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

func set_touch_visible(on: bool) -> void:
	joy_base.visible = on
	joy_stick.visible = on
	hit_btn.visible = on
	crosshair.visible = on
	shop_btn.visible = on

func set_status(credits_text: String, rate_text: String, field_text: String, field_pct: float, boost_text: String) -> void:
	credits_label.text = credits_text
	rate_label.text = rate_text
	field_label.text = field_text
	field_bar.value = field_pct
	boost_label.text = boost_text

func set_toggle_labels(sound_on: bool, vibrate_on: bool) -> void:
	if sound_on:
		btn_sound.text = "Sonido: SI"
	else:
		btn_sound.text = "Sonido: NO"
	if vibrate_on:
		btn_vibrate.text = "Vibración: SI"
	else:
		btn_vibrate.text = "Vibración: NO"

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
	_flash_tween.tween_property(flash_label, "modulate:a", 0.0, 0.6).set_delay(1.2)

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
		shop_list.add_child(b)

func close_shop() -> void:
	shop.visible = false
