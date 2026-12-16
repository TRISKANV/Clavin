extends Node3D

const Sfx = preload("res://scripts/sfx.gd")
const Wood = preload("res://scripts/wood.gd")
const SaveData = preload("res://scripts/save_data.gd")
const HudScript = preload("res://scripts/hud.gd")

enum State { MENU, PLAYING, TRANSITION, WON }

const TOTAL: int = 1000
const BOARD_EVERY: int = 25
const FACE_Z: float = -2.8
const BOARD_Z: float = -3.0
const BOARD_Y: float = 2.2
const NAIL_LEN: float = 0.5
const PROTRUDE: float = 0.4
const CAM_Z: float = -1.45
const CAM_BASE_Y: float = 1.7
const BASE_FOV: float = 65.0
const REST_POS := Vector3(0.42, -0.72, -0.5)
const WIND_POS := Vector3(0.45, -0.55, -0.7)
const STRIKE_POS := Vector3(0.0, -0.5, -0.3)
const REST_ROT: float = -18.0
const POWER_COST: Array = [20, 60, 150]
const SPEED_COST: Array = [15, 40, 90, 200]

var state: State = State.MENU
var data: Dictionary = {}
var hud
var cam: Camera3D
var hammer: Node3D
var hammer_head: Node3D
var head_mat: StandardMaterial3D
var nail: Node3D
var nail_type: int = 0
var nail_needed: float = 5.0
var nail_progress: float = 0.0
var swinging: bool = false
var grade: int = 1
var streak: int = 0
var endless: bool = false
var marker_t: float = 0.0
var shake: float = 0.0
var t_global: float = 0.0
var cam_goal_pos: Vector3 = Vector3(0.0, CAM_BASE_Y, CAM_Z)
var look_goal: Vector3 = Vector3(0.0, BOARD_Y, FACE_Z)
var look_cur: Vector3 = Vector3(0.0, BOARD_Y, FACE_Z)
var board_root: Node3D
var board_textures: Array[ImageTexture] = []
var heads_on_board: Array[Vector2] = []
var sparks: CPUParticles3D
var chips: CPUParticles3D
var flash_light: OmniLight3D
var lamp_pivot: Node3D
var players: Array[AudioStreamPlayer] = []
var player_idx: int = 0
var streams: Dictionary = {}

# ---------------------------------------------------------------- setup

func _ready() -> void:
	randomize()
	data = SaveData.load_data()
	_build_world()
	_build_camera_and_hammer()
	_build_fx()
	_build_audio()
	board_root = _make_board()
	hud = HudScript.new()
	add_child(hud)
	hud.start_pressed.connect(_on_start)
	hud.buy_power.connect(_on_buy_power)
	hud.buy_speed.connect(_on_buy_speed)
	hud.toggle_sound.connect(_on_toggle_sound)
	hud.toggle_vibrate.connect(_on_toggle_vibrate)
	hud.continue_endless.connect(_on_continue)
	hud.restart_all.connect(_on_restart)
	_apply_hammer_skin()
	_refresh_hud()
	_show_menu()

func _mat(c: Color, rough: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

func _add_box(parent: Node, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _add_cyl(parent: Node, radius: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_world() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.05, 0.07)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.3, 0.28)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.05
	e.fog_enabled = true
	e.fog_light_color = Color(0.18, 0.15, 0.13)
	e.fog_density = 0.02
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	sun.light_energy = 0.5
	sun.light_color = Color(0.7, 0.8, 1.0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 10.0
	add_child(sun)

	# texturas de madera
	board_textures.append(Wood.plank_texture(Color(0.72, 0.5, 0.3), 1))
	board_textures.append(Wood.plank_texture(Color(0.66, 0.45, 0.26), 2))
	board_textures.append(Wood.plank_texture(Color(0.78, 0.56, 0.34), 3))
	board_textures.append(Wood.plank_texture(Color(0.6, 0.42, 0.25), 4))
	var floor_mat := _mat(Color(1, 1, 1), 0.9)
	floor_mat.albedo_texture = Wood.plank_texture(Color(0.38, 0.28, 0.2), 9)
	floor_mat.uv1_scale = Vector3(5.0, 4.0, 1.0)

	# habitación
	var wall_mat := _mat(Color(0.28, 0.24, 0.22), 0.95)
	_add_box(self, Vector3(10.0, 0.2, 8.0), Vector3(0.0, -0.1, -0.5), floor_mat)
	_add_box(self, Vector3(10.0, 0.2, 8.0), Vector3(0.0, 5.1, -0.5), wall_mat)
	_add_box(self, Vector3(10.0, 5.2, 0.2), Vector3(0.0, 2.6, -3.5), wall_mat)
	_add_box(self, Vector3(10.0, 5.2, 0.2), Vector3(0.0, 2.6, 3.5), wall_mat)
	_add_box(self, Vector3(0.2, 5.2, 8.0), Vector3(-4.6, 2.6, -0.5), wall_mat)
	_add_box(self, Vector3(0.2, 5.2, 8.0), Vector3(4.6, 2.6, -0.5), wall_mat)

	# soportes del tablón
	var post_mat := _mat(Color(0.3, 0.2, 0.12), 0.9)
	_add_box(self, Vector3(0.25, 4.3, 0.25), Vector3(-3.2, 2.15, BOARD_Z), post_mat)
	_add_box(self, Vector3(0.25, 4.3, 0.25), Vector3(3.2, 2.15, BOARD_Z), post_mat)

	_build_props()
	_build_lamp()

func _build_props() -> void:
	var crate_mat := _mat(Color(0.55, 0.4, 0.22), 0.9)
	_add_box(self, Vector3(0.7, 0.7, 0.7), Vector3(-3.7, 0.35, -2.4), crate_mat)
	_add_box(self, Vector3(0.6, 0.6, 0.6), Vector3(-3.65, 1.0, -2.45), crate_mat)
	_add_box(self, Vector3(0.7, 0.7, 0.7), Vector3(3.7, 0.35, -2.3), crate_mat)
	var barrel_mat := _mat(Color(0.2, 0.3, 0.45), 0.6, 0.3)
	_add_cyl(self, 0.32, 0.9, Vector3(3.7, 0.45, -1.3), barrel_mat)
	_add_cyl(self, 0.32, 0.9, Vector3(3.9, 0.45, -0.6), barrel_mat)
	# mesa de trabajo
	var bench_mat := _mat(Color(0.4, 0.28, 0.16), 0.9)
	_add_box(self, Vector3(0.9, 0.1, 1.8), Vector3(-3.9, 0.95, 0.4), bench_mat)
	for lx in [-4.25, -3.55]:
		for lz in [-0.4, 1.2]:
			_add_box(self, Vector3(0.1, 0.9, 0.1), Vector3(lx, 0.45, lz), bench_mat)
	_add_box(self, Vector3(0.3, 0.12, 0.2), Vector3(-3.9, 1.06, 0.1), _mat(Color(0.7, 0.15, 0.1), 0.5, 0.2))
	_add_box(self, Vector3(0.18, 0.18, 0.18), Vector3(-3.85, 1.1, 0.8), _mat(Color(0.8, 0.7, 0.2), 0.6, 0.3))

func _build_lamp() -> void:
	lamp_pivot = Node3D.new()
	lamp_pivot.position = Vector3(0.0, 5.0, -2.2)
	add_child(lamp_pivot)
	_add_cyl(lamp_pivot, 0.015, 0.9, Vector3(0.0, -0.45, 0.0), _mat(Color(0.1, 0.1, 0.1)))
	_add_cyl(lamp_pivot, 0.3, 0.25, Vector3(0.0, -0.95, 0.0), _mat(Color(0.15, 0.2, 0.15), 0.6, 0.4))
	var bulb_mat := _mat(Color(1.0, 0.9, 0.6))
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.85, 0.5)
	bulb_mat.emission_energy_multiplier = 3.0
	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	bulb.mesh = sm
	bulb.material_override = bulb_mat
	bulb.position = Vector3(0.0, -1.0, 0.0)
	lamp_pivot.add_child(bulb)
	var lamp_light := OmniLight3D.new()
	lamp_light.position = Vector3(0.0, -1.05, 0.0)
	lamp_light.light_color = Color(1.0, 0.82, 0.55)
	lamp_light.light_energy = 2.4
	lamp_light.omni_range = 10.0
	lamp_pivot.add_child(lamp_light)

func _build_camera_and_hammer() -> void:
	cam = Camera3D.new()
	cam.fov = BASE_FOV
	cam.near = 0.05
	cam.far = 40.0
	add_child(cam)
	cam.make_current()
	cam.position = Vector3(0.0, CAM_BASE_Y, CAM_Z)

	hammer = Node3D.new()
	hammer.position = REST_POS
	hammer.rotation_degrees = Vector3(REST_ROT, 0.0, -6.0)
	cam.add_child(hammer)
	var wood_mat := _mat(Color(0.5, 0.31, 0.14), 0.7)
	_add_box(hammer, Vector3(0.09, 1.0, 0.09), Vector3(0.0, 0.5, 0.0), wood_mat)
	_add_box(hammer, Vector3(0.115, 0.32, 0.115), Vector3(0.0, 0.14, 0.0), _mat(Color(0.12, 0.12, 0.14), 0.9))
	hammer_head = Node3D.new()
	hammer_head.position = Vector3(0.0, 1.0, 0.0)
	hammer.add_child(hammer_head)
	head_mat = _mat(Color(0.5, 0.5, 0.55), 0.3, 0.85)
	_add_box(hammer_head, Vector3(0.22, 0.2, 0.34), Vector3(0.0, 0.0, -0.02), head_mat)
	var face := _add_cyl(hammer_head, 0.115, 0.06, Vector3(0.0, 0.0, -0.2), head_mat)
	face.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var claw := _add_box(hammer_head, Vector3(0.1, 0.09, 0.3), Vector3(0.0, -0.02, 0.3), head_mat)
	claw.rotation_degrees = Vector3(-18.0, 0.0, 0.0)

func _apply_hammer_skin() -> void:
	var lvl: int = clampi(int(data["power"]), 1, 4)
	var cols: Array = [Color(0.5, 0.5, 0.55), Color(0.72, 0.74, 0.8), Color(0.9, 0.55, 0.25), Color(0.4, 0.8, 1.0)]
	head_mat.albedo_color = cols[lvl - 1]
	head_mat.emission_enabled = lvl >= 4
	head_mat.emission = Color(0.2, 0.6, 1.0)
	head_mat.emission_energy_multiplier = 1.5
	hammer_head.scale = Vector3.ONE * (1.0 + 0.08 * float(lvl - 1))

func _build_fx() -> void:
	chips = _make_particles(Color(0.85, 0.6, 0.35), 14, 2.5, 0.025, 6.0, false)
	sparks = _make_particles(Color(1.0, 0.85, 0.4), 12, 4.0, 0.015, 5.0, true)
	flash_light = OmniLight3D.new()
	flash_light.light_color = Color(1.0, 0.9, 0.6)
	flash_light.light_energy = 0.0
	flash_light.omni_range = 3.0
	add_child(flash_light)

func _make_particles(col: Color, amount: int, speed: float, size: float, grav: float, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.55
	p.explosiveness = 1.0
	p.direction = Vector3(0.0, 0.0, 1.0)
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -grav, 0.0)
	var bm := BoxMesh.new()
	bm.size = Vector3(size, size, size)
	p.mesh = bm
	var m := _mat(col, 0.6)
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 3.0
	p.material_override = m
	add_child(p)
	return p

func _build_audio() -> void:
	streams = {
		"hit": Sfx.hit(),
		"perfect": Sfx.perfect(),
		"weak": Sfx.weak(),
		"swoosh": Sfx.swoosh(),
		"done": Sfx.chime(PackedFloat32Array([660.0, 880.0, 1100.0])),
		"milestone": Sfx.chime(PackedFloat32Array([523.0, 659.0, 784.0, 1046.0, 1318.0]), 0.1),
		"buy": Sfx.chime(PackedFloat32Array([880.0, 1320.0]), 0.07),
	}
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func _play(key: String, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if not bool(data["sound"]):
		return
	var p: AudioStreamPlayer = players[player_idx]
	player_idx = (player_idx + 1) % players.size()
	p.stream = streams[key]
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()

func _vibrate(ms: int) -> void:
	if bool(data["vibrate"]) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

# ---------------------------------------------------------------- tablón y clavos

func _make_board() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	for i in 4:
		var tex: ImageTexture = board_textures[randi() % board_textures.size()]
		var m := _mat(Color(1, 1, 1), 0.85)
		m.albedo_texture = tex
		var shade: float = randf_range(0.85, 1.05)
		m.albedo_color = Color(shade, shade * 0.97, shade * 0.93)
		_add_box(root, Vector3(6.0, 0.88, 0.4), Vector3(0.0, BOARD_Y - 1.35 + float(i) * 0.9, BOARD_Z), m)
	return root

func _spawn_nail() -> void:
	var idx: int = int(data["done"])
	nail_type = 0
	if idx % 50 == 49:
		nail_type = 2
	elif idx % 10 == 9:
		nail_type = 1
	var radius_mul: float = 1.0
	var col: Color = Color(0.78, 0.78, 0.82)
	var glow: bool = false
	match nail_type:
		0:
			nail_needed = 5.0
		1:
			nail_needed = 8.0
			radius_mul = 1.5
			col = Color(0.85, 0.5, 0.25)
		2:
			nail_needed = 12.0
			radius_mul = 1.8
			col = Color(1.0, 0.82, 0.2)
			glow = true
	nail_progress = 0.0

	nail = Node3D.new()
	board_root.add_child(nail)
	var nm := _mat(col, 0.35, 0.9)
	if glow:
		nm.emission_enabled = true
		nm.emission = Color(1.0, 0.75, 0.1)
		nm.emission_energy_multiplier = 1.2
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03 * radius_mul
	cm.bottom_radius = 0.03 * radius_mul
	cm.height = NAIL_LEN
	shaft.mesh = cm
	shaft.material_override = nm
	nail.add_child(shaft)
	var nh := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.09 * radius_mul
	hm.bottom_radius = 0.09 * radius_mul
	hm.height = 0.03
	nh.mesh = hm
	nh.material_override = nm
	nh.position = Vector3(0.0, NAIL_LEN * 0.5, 0.0)
	nail.add_child(nh)
	nail.rotation_degrees = Vector3(90.0, 0.0, 0.0)

	var pos := Vector2.ZERO
	for attempt in 25:
		pos = Vector2(randf_range(-2.4, 2.4), randf_range(0.9, 3.5))
		var ok: bool = true
		for h in heads_on_board:
			if h.distance_to(pos) < 0.55:
				ok = false
				break
		if ok:
			break
	heads_on_board.append(pos)
	nail.position = Vector3(pos.x, pos.y, 0.0)
	_set_nail_depth(PROTRUDE, false)

	cam_goal_pos = Vector3(pos.x * 0.7, lerpf(CAM_BASE_Y, pos.y, 0.55), CAM_Z)
	look_goal = Vector3(pos.x, pos.y + 0.2, FACE_Z + PROTRUDE)
	_refresh_hud()

func _set_nail_depth(p: float, animate: bool) -> void:
	var z: float = FACE_Z + p - NAIL_LEN * 0.5
	if animate:
		create_tween().tween_property(nail, "position:z", z, 0.05)
	else:
		nail.position.z = z

# ---------------------------------------------------------------- bucle

func _marker_value() -> float:
	return absf(fposmod(marker_t * 0.9, 2.0) - 1.0)

func _process(delta: float) -> void:
	t_global += delta
	if state == State.PLAYING:
		marker_t += delta
		data["time"] = float(data["time"]) + delta
	hud.set_marker(_marker_value())

	cam.position = cam.position.lerp(cam_goal_pos, 1.0 - exp(-delta * 6.0))
	look_cur = look_cur.lerp(look_goal, 1.0 - exp(-delta * 7.0))
	cam.position += Vector3(sin(t_global * 1.3) * 0.01, sin(t_global * 1.7) * 0.008, 0.0)
	cam.look_at(look_cur)
	if shake > 0.001:
		cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.06
		cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.06
		shake = maxf(0.0, shake - delta * 4.0)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	lamp_pivot.rotation.z = sin(t_global * 0.8) * 0.03

func _unhandled_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null:
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_try_swing()
	elif ev.is_action_pressed("ui_accept"):
		_try_swing()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveData.save_data(data)

# ---------------------------------------------------------------- golpe

func _try_swing() -> void:
	if state != State.PLAYING or swinging or nail == null:
		return
	swinging = true
	var d: float = absf(_marker_value() - 0.5)
	if d <= 0.1:
		grade = 2
	elif d <= 0.3:
		grade = 1
	else:
		grade = 0
	_animate_swing()

func _animate_swing() -> void:
	var sf: float = maxf(0.45, 1.0 - 0.12 * float(int(data["speed"])))
	_play("swoosh", -6.0, randf_range(0.9, 1.1))
	var t := create_tween()
	t.tween_property(hammer, "rotation_degrees:x", 0.0, 0.09 * sf).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(hammer, "position", WIND_POS, 0.09 * sf)
	t.tween_property(hammer, "rotation_degrees:x", -64.0, 0.09 * sf).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(hammer, "position", STRIKE_POS, 0.09 * sf)
	t.tween_callback(_impact)
	t.tween_property(hammer, "rotation_degrees:x", REST_ROT, 0.2 * sf).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(hammer, "position", REST_POS, 0.2 * sf)
	t.tween_callback(_swing_done)

func _swing_done() -> void:
	swinging = false

func _impact() -> void:
	if nail == null:
		return
	var power: int = int(data["power"])
	var mult: float = 0.5
	if grade == 1:
		mult = 1.0
	elif grade == 2:
		mult = 2.0
	nail_progress = minf(nail_needed, nail_progress + float(power) * mult)
	data["hits"] = int(data["hits"]) + 1

	if grade == 2:
		streak += 1
	elif grade == 0:
		streak = 0
	if streak > int(data["best_streak"]):
		data["best_streak"] = streak
	if grade == 2:
		data["coins"] = int(data["coins"]) + 1 + mini(streak / 5, 5)

	_set_nail_depth(PROTRUDE * (1.0 - nail_progress / nail_needed), true)
	_hit_effects()

	if grade == 2:
		if streak >= 3:
			hud.flash_text("¡PERFECTO! x%d" % streak, Color(0.5, 1.0, 0.4), 56)
		else:
			hud.flash_text("¡PERFECTO!", Color(0.5, 1.0, 0.4), 56)
	elif grade == 0:
		hud.flash_text("Flojo...", Color(0.75, 0.75, 0.75), 36)

	if nail_progress >= nail_needed:
		_finish_nail()
	else:
		_refresh_hud()

func _hit_effects() -> void:
	var head_world: Vector3 = nail.global_position + Vector3(0.0, 0.0, NAIL_LEN * 0.5)
	chips.global_position = head_world
	chips.amount = 14
	chips.restart()
	chips.emitting = true
	sparks.global_position = head_world
	sparks.amount = 24 if grade == 2 else 10
	sparks.restart()
	sparks.emitting = true

	flash_light.global_position = head_world + Vector3(0.0, 0.0, 0.3)
	flash_light.light_energy = 6.0 if grade == 2 else 2.5
	create_tween().tween_property(flash_light, "light_energy", 0.0, 0.15)

	var amp: float = 0.6
	var key: String = "hit"
	var pitch: float = randf_range(0.93, 1.07)
	if grade == 2:
		amp = 1.0
		key = "perfect"
	elif grade == 0:
		amp = 0.3
		key = "weak"
	shake = maxf(shake, amp)
	_play(key, 0.0, pitch)
	_vibrate(60 if grade == 2 else 30)

	var ft := create_tween()
	ft.tween_property(cam, "fov", BASE_FOV - 4.0 * amp, 0.04)
	ft.tween_property(cam, "fov", BASE_FOV, 0.1)

func _finish_nail() -> void:
	var reward: int = 2
	match nail_type:
		1:
			reward = 6
		2:
			reward = 20
	data["coins"] = int(data["coins"]) + reward
	data["done"] = int(data["done"]) + 1
	var done: int = int(data["done"])
	SaveData.save_data(data)

	var is_milestone: bool = done % 100 == 0
	if is_milestone:
		_play("milestone", 0.0, 1.0)
		shake = 1.0
		_vibrate(200)
		hud.flash_text("¡%d CLAVOS!" % done, Color(1.0, 0.85, 0.3), 72)
	else:
		_play("done", -3.0, 1.0)
		get_tree().create_timer(0.3).timeout.connect(func(): hud.flash_text("+%d monedas" % reward, Color(1.0, 0.85, 0.3), 42))
	_refresh_hud()

	if done >= TOTAL and not endless:
		_win()
	elif done % BOARD_EVERY == 0:
		_swap_board()
	else:
		_spawn_nail()

func _swap_board() -> void:
	state = State.TRANSITION
	heads_on_board.clear()
	cam_goal_pos = Vector3(0.0, CAM_BASE_Y, CAM_Z)
	look_goal = Vector3(0.0, BOARD_Y, FACE_Z)
	var old: Node3D = board_root
	board_root = _make_board()
	board_root.position.x = 9.0
	_play("hit", -4.0, 0.6)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(old, "position:x", -9.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(board_root, "position:x", 0.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(0.3)
	t.chain().tween_callback(_after_swap.bind(old))

func _after_swap(old: Node3D) -> void:
	old.queue_free()
	state = State.PLAYING
	_spawn_nail()

func _win() -> void:
	state = State.WON
	hud.set_playing(false)
	var secs: int = int(float(data["time"]))
	var info: String = "Tiempo jugado: %d min %02d s\nGolpes: %d\nMejor racha de perfectos: %d" % [int(secs / 60.0), secs % 60, int(data["hits"]), int(data["best_streak"])]
	hud.show_win(info)

# ---------------------------------------------------------------- menús y mejoras

func _show_menu() -> void:
	state = State.MENU
	hud.set_playing(false)
	var info: String = "Tocá la pantalla para golpear.\nAcertá la zona verde para golpes perfectos.\nGanás monedas para mejorar el martillo."
	if int(data["done"]) > 0:
		info = "Progreso guardado: %d / %d clavos\n\n" % [int(data["done"]), TOTAL] + info
	hud.show_menu(info)

func _on_start() -> void:
	hud.hide_menu()
	endless = int(data["done"]) >= TOTAL
	state = State.PLAYING
	hud.set_playing(true)
	_spawn_nail()

func _on_continue() -> void:
	hud.hide_win()
	endless = true
	hud.set_playing(true)
	_swap_board()

func _on_restart() -> void:
	hud.hide_win()
	data["done"] = 0
	data["hits"] = 0
	data["time"] = 0.0
	streak = 0
	endless = false
	SaveData.save_data(data)
	hud.set_playing(true)
	_swap_board()

func _on_buy_power() -> void:
	var lvl: int = int(data["power"])
	if lvl >= 4:
		return
	var cost: int = int(POWER_COST[lvl - 1])
	if int(data["coins"]) < cost:
		return
	data["coins"] = int(data["coins"]) - cost
	data["power"] = lvl + 1
	_apply_hammer_skin()
	_play("buy", 0.0, 1.0)
	hud.flash_text("¡Martillo mejorado!", Color(0.5, 0.85, 1.0), 48)
	SaveData.save_data(data)
	_refresh_hud()

func _on_buy_speed() -> void:
	var lvl: int = int(data["speed"])
	if lvl >= 4:
		return
	var cost: int = int(SPEED_COST[lvl])
	if int(data["coins"]) < cost:
		return
	data["coins"] = int(data["coins"]) - cost
	data["speed"] = lvl + 1
	_play("buy", 0.0, 1.2)
	hud.flash_text("¡Brazo más rápido!", Color(0.5, 0.85, 1.0), 48)
	SaveData.save_data(data)
	_refresh_hud()

func _on_toggle_sound() -> void:
	data["sound"] = not bool(data["sound"])
	SaveData.save_data(data)
	_refresh_hud()

func _on_toggle_vibrate() -> void:
	data["vibrate"] = not bool(data["vibrate"])
	SaveData.save_data(data)
	_refresh_hud()

func _refresh_hud() -> void:
	var done: int = int(data["done"])
	var coins: int = int(data["coins"])
	var power: int = int(data["power"])
	var speed: int = int(data["speed"])
	hud.set_stats(done, TOTAL, coins, streak, endless)
	if nail != null:
		var names: Array = ["Clavo", "Clavo grande", "CLAVO DORADO"]
		hud.set_nail_info(str(names[nail_type]), nail_progress, nail_needed)
	var ptxt: String = "Martillo Nv%d  MAX" % power
	var pon: bool = false
	if power < 4:
		var pc: int = int(POWER_COST[power - 1])
		ptxt = "Martillo Nv%d -> %d  (%d monedas)" % [power, power + 1, pc]
		pon = coins >= pc
	var stxt: String = "Brazo Nv%d  MAX" % speed
	var son: bool = false
	if speed < 4:
		var sc: int = int(SPEED_COST[speed])
		stxt = "Brazo Nv%d -> %d  (%d monedas)" % [speed, speed + 1, sc]
		son = coins >= sc
	hud.set_upgrades(ptxt, pon, stxt, son)
	hud.set_toggle_labels(bool(data["sound"]), bool(data["vibrate"]))
