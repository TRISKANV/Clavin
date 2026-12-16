extends CanvasLayer
# Interfaz del juego, construida por código.

signal start_pressed
signal buy_power
signal buy_speed
signal toggle_sound
signal toggle_vibrate
signal continue_endless
signal restart_all

const BAR_W: float = 500.0

var counter: Label
var total_bar: ProgressBar
var coins_label: Label
var streak_label: Label
var nail_label: Label
var flash_label: Label
var bar: Control
var marker: ColorRect
var btn_power: Button
var btn_speed: Button
var btn_sound: Button
var btn_vibrate: Button
var menu: Control
var menu_info: Label
var win_panel: Control
var win_info: Label
var play_ui: Array[Control] = []
var _flash_tween: Tween

func _ready() -> void:
	layer = 10
	_build_vignette()
	_build_top()
	_build_bottom()
	_build_menu()
	_build_win()
	set_playing(false)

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

func _build_vignette() -> void:
	var v := ColorRect.new()
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment() {\n\tvec2 uv = UV - 0.5;\n\tfloat v = smoothstep(0.35, 0.95, length(uv * vec2(1.2, 1.0)));\n\tCOLOR = vec4(0.0, 0.0, 0.0, v * 0.55);\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	v.material = m
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(v, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	add_child(v)

func _build_top() -> void:
	counter = _label("Clavos 0 / 1000", 40)
	counter.position = Vector2(24, 14)
	add_child(counter)

	total_bar = ProgressBar.new()
	total_bar.max_value = 1000.0
	total_bar.show_percentage = false
	total_bar.position = Vector2(24, 68)
	total_bar.size = Vector2(360, 16)
	total_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(total_bar)

	coins_label = _label("Monedas: 0", 34, Color(1.0, 0.85, 0.3))
	_place(coins_label, Control.PRESET_TOP_RIGHT, -340, 14, -24, 58)
	coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(coins_label)

	nail_label = _label("", 30)
	_place(nail_label, Control.PRESET_CENTER_TOP, -250, 14, 250, 54)
	nail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(nail_label)

	streak_label = _label("", 34, Color(1.0, 0.6, 0.2))
	_place(streak_label, Control.PRESET_CENTER_TOP, -250, 56, 250, 100)
	streak_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(streak_label)

	btn_sound = _button("Sonido: SI", 22)
	_place(btn_sound, Control.PRESET_TOP_RIGHT, -210, 70, -24, 116)
	btn_sound.pressed.connect(func(): toggle_sound.emit())
	add_child(btn_sound)

	btn_vibrate = _button("Vibración: SI", 22)
	_place(btn_vibrate, Control.PRESET_TOP_RIGHT, -210, 124, -24, 170)
	btn_vibrate.pressed.connect(func(): toggle_vibrate.emit())
	add_child(btn_vibrate)

func _build_bottom() -> void:
	bar = Control.new()
	_place(bar, Control.PRESET_CENTER_BOTTOM, -250, -74, 250, -36)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.position = Vector2(0, 0)
	bg.size = Vector2(BAR_W, 38)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(bg)
	var good := ColorRect.new()
	good.color = Color(0.9, 0.75, 0.2, 0.55)
	good.position = Vector2(BAR_W * 0.2, 4)
	good.size = Vector2(BAR_W * 0.6, 30)
	good.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(good)
	var perfect := ColorRect.new()
	perfect.color = Color(0.2, 0.9, 0.3, 0.85)
	perfect.position = Vector2(BAR_W * 0.4, 4)
	perfect.size = Vector2(BAR_W * 0.2, 30)
	perfect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(perfect)
	marker = ColorRect.new()
	marker.color = Color(1, 1, 1, 1)
	marker.position = Vector2(BAR_W * 0.5 - 4.0, -3)
	marker.size = Vector2(8, 44)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(marker)
	play_ui.append(bar)

	btn_power = _button("Martillo", 22)
	_place(btn_power, Control.PRESET_BOTTOM_LEFT, 24, -136, 360, -80)
	btn_power.pressed.connect(func(): buy_power.emit())
	add_child(btn_power)
	play_ui.append(btn_power)

	btn_speed = _button("Brazo", 22)
	_place(btn_speed, Control.PRESET_BOTTOM_LEFT, 24, -70, 360, -14)
	btn_speed.pressed.connect(func(): buy_speed.emit())
	add_child(btn_speed)
	play_ui.append(btn_speed)

	flash_label = _label("", 56)
	_place(flash_label, Control.PRESET_CENTER, -400, -230, 400, -150)
	flash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flash_label.pivot_offset = Vector2(400, 40)
	flash_label.modulate.a = 0.0
	add_child(flash_label)

func _overlay_bg() -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.7)
	_place(bg, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	return bg

func _build_menu() -> void:
	menu = Control.new()
	_place(menu, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(_overlay_bg())
	var vb := VBoxContainer.new()
	_place(vb, Control.PRESET_CENTER, -400, -220, 400, 220)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 20)
	menu.add_child(vb)
	var title := _label("1000 CLAVOS", 88, Color(1.0, 0.8, 0.3))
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

func _build_win() -> void:
	win_panel = Control.new()
	_place(win_panel, Control.PRESET_FULL_RECT, 0, 0, 0, 0)
	win_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win_panel.add_child(_overlay_bg())
	var vb := VBoxContainer.new()
	_place(vb, Control.PRESET_CENTER, -400, -240, 400, 240)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	win_panel.add_child(vb)
	var title := _label("¡MAESTRO CARPINTERO!", 64, Color(1.0, 0.85, 0.3))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	win_info = _label("", 30)
	win_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(win_info)
	var b1 := _button("Seguir clavando (infinito)", 30)
	b1.custom_minimum_size = Vector2(440, 64)
	b1.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b1.pressed.connect(func(): continue_endless.emit())
	vb.add_child(b1)
	var b2 := _button("Empezar de nuevo (conservo mejoras)", 26)
	b2.custom_minimum_size = Vector2(440, 60)
	b2.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b2.pressed.connect(func(): restart_all.emit())
	vb.add_child(b2)
	add_child(win_panel)
	win_panel.visible = false

# ---------- API ----------

func set_playing(on: bool) -> void:
	for c in play_ui:
		c.visible = on

func set_marker(m: float) -> void:
	marker.position.x = m * BAR_W - 4.0

func set_stats(done: int, total: int, coins: int, streak: int, endless: bool) -> void:
	if endless:
		counter.text = "Clavos %d (infinito)" % done
	else:
		counter.text = "Clavos %d / %d" % [done, total]
	total_bar.value = float(done)
	coins_label.text = "Monedas: %d" % coins
	if streak >= 2:
		streak_label.text = "Racha x%d" % streak
	else:
		streak_label.text = ""

func set_nail_info(name_text: String, progress: float, needed: float) -> void:
	nail_label.text = "%s   %d / %d" % [name_text, int(progress), int(needed)]

func set_upgrades(power_text: String, power_on: bool, speed_text: String, speed_on: bool) -> void:
	btn_power.text = power_text
	btn_power.disabled = not power_on
	btn_speed.text = speed_text
	btn_speed.disabled = not speed_on

func set_toggle_labels(sound_on: bool, vibrate_on: bool) -> void:
	if sound_on:
		btn_sound.text = "Sonido: SI"
	else:
		btn_sound.text = "Sonido: NO"
	if vibrate_on:
		btn_vibrate.text = "Vibración: SI"
	else:
		btn_vibrate.text = "Vibración: NO"

func flash_text(text: String, color: Color, font_size: int = 56) -> void:
	flash_label.text = text
	flash_label.add_theme_font_size_override("font_size", font_size)
	flash_label.add_theme_color_override("font_color", color)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	flash_label.modulate.a = 1.0
	flash_label.scale = Vector2(1.4, 1.4)
	_flash_tween = create_tween()
	_flash_tween.tween_property(flash_label, "scale", Vector2.ONE, 0.15)
	_flash_tween.tween_property(flash_label, "modulate:a", 0.0, 0.5).set_delay(0.35)

func show_menu(info: String) -> void:
	menu_info.text = info
	menu.visible = true

func hide_menu() -> void:
	menu.visible = false

func show_win(info: String) -> void:
	win_info.text = info
	win_panel.visible = true

func hide_win() -> void:
	win_panel.visible = false
