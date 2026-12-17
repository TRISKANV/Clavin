extends Node3D

const Sfx = preload("res://scripts/sfx.gd")
const SaveData = preload("res://scripts/save_data.gd")
const HudScript = preload("res://scripts/hud.gd")

enum State { MENU, PLAYING, SHOP }

const CELL: float = 2.0
const REACH: float = 3.2
const MIN_REACH: float = 0.9
const EYE_H: float = 1.6
const WALK_SPEED: float = 4.5
const JOY_R: float = 90.0
const LOOK_SENS: float = 0.22
const BASE_FOV: float = 70.0
const REST_POS := Vector3(0.42, -0.72, -0.5)
const WIND_POS := Vector3(0.45, -0.55, -0.7)
const STRIKE_POS := Vector3(0.0, -0.5, -0.3)
const REST_ROT: float = -18.0

const TOOL_NAMES: Array = ["Martillo", "Mazo de madera", "Maza de hierro", "Martillo gigante", "Martillo de obra", "Martillo cósmico", "Martillo del infinito"]
const TOOL_RADIUS: Array = [0.35, 0.6, 1.0, 1.6, 2.4, 3.5, 5.0]
const TOOL_COST: Array = [0, 40, 300, 2500, 20000, 150000, 1200000]
const ARM_COST: Array = [30, 150, 800, 5000, 40000]
const MOTOR_COST: Array = [200, 1500, 12000, 90000, 700000]
const MAX_MACHINES: int = 20
const NAIL_VALUE: Array = [1, 3, 10, 50, 500]
const NAIL_SCALE: Array = [1.0, 1.25, 1.5, 1.9, 2.4]
const NAIL_NAMES: Array = ["Normal", "Cobre", "Plata", "Oro", "Arcoíris"]
const NAIL_COLORS: Array = [Color(0.45, 0.4, 0.38), Color(0.9, 0.45, 0.2), Color(0.85, 0.92, 1.0), Color(1.0, 0.8, 0.1), Color(1.0, 0.3, 0.8)]
const DECO_AT: Array = [50, 300, 1500, 6000, 25000]
const DECO_NAMES: Array = ["Farol", "Macetas", "Banco", "Bandera", "Huerta"]
const HEAD_COLORS: Array = [Color(0.5, 0.5, 0.55), Color(0.6, 0.4, 0.2), Color(0.72, 0.74, 0.8), Color(0.9, 0.55, 0.25), Color(0.4, 0.8, 1.0), Color(0.7, 0.4, 1.0), Color(1.0, 0.85, 0.3)]

var state: State = State.MENU
var data: Dictionary = {}
var hud

var player: Node3D
var cam: Camera3D
var hammer: Node3D
var hammer_head: Node3D
var head_mat: StandardMaterial3D
var ring: MeshInstance3D
var yaw: float = 3.14159
var pitch: float = 0.0
var t_global: float = 0.0
var swinging: bool = false

# touch
var joy_id: int = -1
var joy_origin: Vector2 = Vector2.ZERO
var joy_vec: Vector2 = Vector2.ZERO
var look_id: int = -1
var hit_id: int = -1

# campo
var nail_mesh: ArrayMesh
var nail_mi: MultiMeshInstance3D
var field_radius: float = 40.0
var field_n: int = 0
var npos: PackedVector2Array = PackedVector2Array()
var ntype: PackedByteArray = PackedByteArray()
var alive: PackedByteArray = PackedByteArray()
var alive_count: int = 0
var grid: Dictionary = {}

# máquinas, decoraciones
var machines: Array = []
var deco_built: Array = [false, false, false, false, false]
var income_acc: float = 0.0
var rate: float = 0.0
var rate_timer: float = 0.0
var status_timer: float = 0.0
var save_timer: float = 0.0
var tick_cooldown: float = 0.0
var popup_cooldown: float = 0.0

# efectos / audio
var dust: CPUParticles3D
var sparks: CPUParticles3D
var players: Array[AudioStreamPlayer] = []
var player_idx: int = 0
var streams: Dictionary = {}
var shake: float = 0.0

# ---------------------------------------------------------------- inicio

func _ready() -> void:
	randomize()
	data = SaveData.load_data()
	if int(data["field_seed"]) == 0:
		data["field_seed"] = (randi() % 2000000000) + 1
	_build_audio()
	_build_world()
	_build_player()
	_build_fx()
	nail_mesh = _make_nail_mesh()
	_setup_field(true)
	hud = HudScript.new()
	add_child(hud)
	hud.start_pressed.connect(_on_start)
	hud.shop_pressed.connect(_on_shop_open)
	hud.shop_closed.connect(_on_shop_close)
	hud.shop_buy.connect(_on_shop_buy)
	hud.toggle_sound.connect(_on_toggle_sound)
	hud.toggle_vibrate.connect(_on_toggle_vibrate)
	_apply_hammer_skin()
	for i in int(data["machines"]):
		_spawn_machine()
	for i in DECO_AT.size():
		if int(data["total_cleared"]) >= int(DECO_AT[i]):
			_build_deco(i)
	player.position = Vector3(float(data["px"]), 0.0, float(data["pz"]))
	yaw = float(data["yaw"])
	_apply_look()
	hud.set_toggle_labels(bool(data["sound"]), bool(data["vibrate"]))
	_refresh_status()
	state = State.MENU
	var info: String = "Caminá con el joystick (izquierda).\nMirá arrastrando el dedo a la derecha.\nMantené GOLPE para clavar los clavos.\nGanás créditos: mejorá herramientas y comprá máquinas."
	if int(data["total_cleared"]) > 0:
		info = "Progreso guardado: %d clavos clavados\n\n" % int(data["total_cleared"]) + info
	hud.show_menu(info)

func _on_start() -> void:
	hud.hide_menu()
	state = State.PLAYING
	hud.flash_text("¡Hay clavos por todos lados!", Color(1.0, 0.9, 0.5), 44)

# ---------------------------------------------------------------- audio

func _build_audio() -> void:
	streams = {
		"hit": Sfx.hit(),
		"weak": Sfx.weak(),
		"swoosh": Sfx.swoosh(),
		"perfect": Sfx.perfect(),
		"done": Sfx.chime(PackedFloat32Array([660.0, 880.0, 1100.0])),
		"milestone": Sfx.chime(PackedFloat32Array([523.0, 659.0, 784.0, 1046.0, 1318.0]), 0.1),
		"buy": Sfx.chime(PackedFloat32Array([880.0, 1320.0]), 0.07),
	}
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)

func _play(key: String, vol_db: float = 0.0, pitch_s: float = 1.0) -> void:
	if not bool(data["sound"]):
		return
	var p: AudioStreamPlayer = players[player_idx]
	player_idx = (player_idx + 1) % players.size()
	p.stream = streams[key]
	p.volume_db = vol_db
	p.pitch_scale = pitch_s
	p.play()

func _vibrate(ms: int) -> void:
	if bool(data["vibrate"]) and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

# ---------------------------------------------------------------- mundo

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

func _add_sphere(parent: Node, radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	mi.mesh = s
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _make_ground_texture() -> ImageTexture:
	var img := Image.create(128, 128, true, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.08
	for y in 128:
		for x in 128:
			var n: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			var n2: float = noise.get_noise_2d(float(x) * 4.0, float(y) * 4.0) * 0.5 + 0.5
			var k: float = 0.7 + 0.3 * n + 0.12 * n2
			img.set_pixel(x, y, Color(clampf(0.22 * k, 0.0, 1.0), clampf(0.5 * k, 0.0, 1.0), clampf(0.16 * k, 0.0, 1.0)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _build_world() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.3, 0.5, 0.85)
	sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
	sky_mat.ground_horizon_color = Color(0.7, 0.8, 0.7)
	sky_mat.ground_bottom_color = Color(0.4, 0.5, 0.4)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	e.fog_light_color = Color(0.75, 0.85, 0.95)
	e.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
	sun.light_energy = 1.1
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)

	# suelo
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(300.0, 300.0)
	ground.mesh = pm
	var gm := _mat(Color(1, 1, 1), 1.0)
	gm.albedo_texture = _make_ground_texture()
	gm.uv1_scale = Vector3(100.0, 100.0, 1.0)
	ground.material_override = gm
	add_child(ground)

	_build_house()
	_build_trees()

	# anillo de puntería
	ring = MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 1.0
	rc.bottom_radius = 1.0
	rc.height = 0.02
	rc.radial_segments = 32
	ring.mesh = rc
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1, 1, 1, 0.28)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)

func _build_house() -> void:
	var house := Node3D.new()
	add_child(house)
	_add_box(house, Vector3(5.0, 2.6, 4.0), Vector3(0.0, 1.3, 0.0), _mat(Color(0.92, 0.85, 0.7), 0.9))
	var roof := MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(5.8, 1.5, 4.6)
	roof.mesh = pr
	roof.material_override = _mat(Color(0.6, 0.2, 0.15), 0.8)
	roof.position = Vector3(0.0, 3.35, 0.0)
	house.add_child(roof)
	_add_box(house, Vector3(0.9, 1.8, 0.1), Vector3(0.0, 0.9, 2.03), _mat(Color(0.4, 0.25, 0.12), 0.8))
	var glass := _mat(Color(0.6, 0.8, 1.0), 0.2)
	glass.emission_enabled = true
	glass.emission = Color(0.9, 0.85, 0.6)
	glass.emission_energy_multiplier = 0.6
	_add_box(house, Vector3(0.8, 0.8, 0.1), Vector3(-1.5, 1.5, 2.03), glass)
	_add_box(house, Vector3(0.8, 0.8, 0.1), Vector3(1.5, 1.5, 2.03), glass)
	_add_box(house, Vector3(0.6, 1.4, 0.6), Vector3(1.6, 3.4, -0.8), _mat(Color(0.5, 0.4, 0.35), 0.9))
	_add_box(house, Vector3(1.6, 0.05, 3.0), Vector3(0.0, 0.03, 3.6), _mat(Color(0.5, 0.38, 0.25), 1.0))

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var count: int = 90
	var trunk_mm := MultiMesh.new()
	trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
	var tm := CylinderMesh.new()
	tm.top_radius = 0.15
	tm.bottom_radius = 0.22
	tm.height = 2.2
	tm.radial_segments = 6
	trunk_mm.mesh = tm
	trunk_mm.instance_count = count
	var leaf_mm := MultiMesh.new()
	leaf_mm.transform_format = MultiMesh.TRANSFORM_3D
	var lm := SphereMesh.new()
	lm.radius = 1.4
	lm.height = 3.0
	lm.radial_segments = 8
	lm.rings = 4
	leaf_mm.mesh = lm
	leaf_mm.instance_count = count
	for i in count:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(62.0, 120.0)
		var s: float = rng.randf_range(0.8, 1.5)
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var b := Basis.from_scale(Vector3(s, s, s))
		trunk_mm.set_instance_transform(i, Transform3D(b, pos + Vector3(0.0, 1.1 * s, 0.0)))
		leaf_mm.set_instance_transform(i, Transform3D(b, pos + Vector3(0.0, 3.2 * s, 0.0)))
	var tmi := MultiMeshInstance3D.new()
	tmi.multimesh = trunk_mm
	tmi.material_override = _mat(Color(0.35, 0.22, 0.12), 0.9)
	tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tmi)
	var lmi := MultiMeshInstance3D.new()
	lmi.multimesh = leaf_mm
	lmi.material_override = _mat(Color(0.15, 0.4, 0.15), 0.9)
	lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lmi)

func _build_deco(i: int) -> void:
	if bool(deco_built[i]):
		return
	deco_built[i] = true
	var root := Node3D.new()
	add_child(root)
	match i:
		0:
			_add_cyl(root, 0.05, 2.0, Vector3(2.6, 1.0, 4.2), _mat(Color(0.15, 0.15, 0.15), 0.6, 0.5))
			var lamp_mat := _mat(Color(1.0, 0.9, 0.6))
			lamp_mat.emission_enabled = true
			lamp_mat.emission = Color(1.0, 0.85, 0.5)
			lamp_mat.emission_energy_multiplier = 2.5
			_add_sphere(root, 0.18, Vector3(2.6, 2.1, 4.2), lamp_mat)
			var l := OmniLight3D.new()
			l.position = Vector3(2.6, 2.1, 4.2)
			l.light_color = Color(1.0, 0.85, 0.55)
			l.light_energy = 1.2
			l.omni_range = 6.0
			root.add_child(l)
		1:
			for k in 3:
				var x: float = -1.4 - 0.5 * float(k)
				_add_cyl(root, 0.18, 0.3, Vector3(x, 0.15, 2.8), _mat(Color(0.7, 0.35, 0.2), 0.9))
				_add_sphere(root, 0.22, Vector3(x, 0.45, 2.8), _mat(Color(0.2, 0.6, 0.25), 0.9))
		2:
			var wood := _mat(Color(0.5, 0.33, 0.18), 0.9)
			_add_box(root, Vector3(1.4, 0.1, 0.45), Vector3(-3.4, 0.5, 3.6), wood)
			_add_box(root, Vector3(1.4, 0.45, 0.08), Vector3(-3.4, 0.8, 3.42), wood)
			_add_box(root, Vector3(0.1, 0.5, 0.4), Vector3(-3.95, 0.25, 3.6), wood)
			_add_box(root, Vector3(0.1, 0.5, 0.4), Vector3(-2.85, 0.25, 3.6), wood)
		3:
			_add_cyl(root, 0.05, 3.5, Vector3(4.6, 1.75, 1.0), _mat(Color(0.8, 0.8, 0.8), 0.5, 0.5))
			_add_box(root, Vector3(1.0, 0.6, 0.03), Vector3(5.1, 3.1, 1.0), _mat(Color(0.9, 0.2, 0.2), 0.9))
		4:
			var soil := _mat(Color(0.3, 0.2, 0.12), 1.0)
			for k in 3:
				var z: float = -1.5 + 1.1 * float(k)
				_add_box(root, Vector3(1.8, 0.2, 0.7), Vector3(-5.0, 0.1, z), soil)
				for j in 4:
					_add_sphere(root, 0.12, Vector3(-5.6 + 0.4 * float(j), 0.3, z), _mat(Color(0.2, 0.7, 0.2), 0.9))

func _build_player() -> void:
	player = Node3D.new()
	add_child(player)
	cam = Camera3D.new()
	cam.fov = BASE_FOV
	cam.near = 0.05
	cam.far = 300.0
	cam.position = Vector3(0.0, EYE_H, 0.0)
	player.add_child(cam)
	cam.make_current()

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
	var lvl: int = clampi(int(data["tool"]), 0, TOOL_RADIUS.size() - 1)
	head_mat.albedo_color = HEAD_COLORS[lvl]
	head_mat.emission_enabled = lvl >= 4
	head_mat.emission = HEAD_COLORS[lvl]
	head_mat.emission_energy_multiplier = 1.0
	hammer_head.scale = Vector3.ONE * (1.0 + 0.16 * float(lvl))

func _build_fx() -> void:
	dust = _make_particles(Color(0.55, 0.45, 0.3), 18, 3.0, 0.07, 9.0, false)
	sparks = _make_particles(Color(1.0, 0.85, 0.4), 22, 5.0, 0.04, 8.0, true)

func _make_particles(col: Color, amount: int, speed: float, size: float, grav: float, glow: bool) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.6
	p.explosiveness = 1.0
	p.direction = Vector3(0.0, 1.0, 0.0)
	p.spread = 60.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0.0, -grav, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3
	var bm := BoxMesh.new()
	bm.size = Vector3(size, size, size)
	p.mesh = bm
	var m := _mat(col, 0.7)
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 3.0
	p.material_override = m
	add_child(p)
	return p

# ---------------------------------------------------------------- campo de clavos

func _make_nail_mesh() -> ArrayMesh:
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.018
	shaft.bottom_radius = 0.018
	shaft.height = 0.32
	shaft.radial_segments = 5
	shaft.rings = 1
	var head := CylinderMesh.new()
	head.top_radius = 0.06
	head.bottom_radius = 0.06
	head.height = 0.02
	head.radial_segments = 6
	head.rings = 1
	var st := SurfaceTool.new()
	st.append_from(shaft, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)))
	st.append_from(head, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.33, 0.0)))
	var mesh: ArrayMesh = st.commit()
	return mesh

func _setup_field(first: bool) -> void:
	var level: int = int(data["field_level"])
	field_radius = 40.0 + 6.0 * float(level)
	var n: int = mini(8000 + 2000 * level, 16000)
	field_n = n
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data["field_seed"])
	npos = PackedVector2Array()
	npos.resize(n)
	ntype = PackedByteArray()
	ntype.resize(n)
	alive = PackedByteArray()
	alive.resize(n)
	grid.clear()

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = nail_mesh
	mm.instance_count = n

	for i in n:
		var a: float = rng.randf() * TAU
		var r: float = sqrt(lerpf(25.0, field_radius * field_radius, rng.randf()))
		var pos := Vector2(cos(a) * r, sin(a) * r)
		var rmul: float = 1.0 + r / 40.0 + 0.3 * float(level)
		var roll: float = rng.randf()
		var t: int = 0
		if roll < 0.0005 * rmul:
			t = 4
		elif roll < 0.0045 * rmul:
			t = 3
		elif roll < 0.0245 * rmul:
			t = 2
		elif roll < 0.0845 * rmul:
			t = 1
		var tilt: float = rng.randf_range(0.35, 1.1)
		var yw: float = rng.randf() * TAU
		var sc: float = float(NAIL_SCALE[t])
		var b: Basis = Basis(Vector3.UP, yw) * Basis(Vector3.RIGHT, tilt)
		b = b.scaled(Vector3.ONE * sc)
		mm.set_instance_transform(i, Transform3D(b, Vector3(pos.x, 0.0, pos.y)))
		var col: Color = NAIL_COLORS[t]
		if t == 4:
			col = Color.from_hsv(rng.randf(), 0.8, 1.0)
		elif t == 0:
			col = col.darkened(rng.randf_range(0.0, 0.3))
		mm.set_instance_color(i, col)
		npos[i] = pos
		ntype[i] = t
		alive[i] = 1
		var key := Vector2i(floori(pos.x / CELL), floori(pos.y / CELL))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(i)

	if nail_mi == null:
		nail_mi = MultiMeshInstance3D.new()
		var nm := StandardMaterial3D.new()
		nm.vertex_color_use_as_albedo = true
		nm.metallic = 0.6
		nm.roughness = 0.45
		nail_mi.material_override = nm
		nail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(nail_mi)
	nail_mi.multimesh = mm

	alive_count = n
	if first:
		var saved: PackedByteArray = data["alive"]
		if saved.size() == n:
			for i in n:
				if saved[i] == 0:
					_hide_nail(i)
	for m in machines:
		m["has"] = false

func _hide_nail(i: int) -> void:
	if alive[i] == 1:
		alive_count -= 1
	alive[i] = 0
	nail_mi.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))

func _nails_in_radius(p: Vector3, r: float) -> Array[int]:
	var out: Array[int] = []
	var cx0: int = floori((p.x - r) / CELL)
	var cx1: int = floori((p.x + r) / CELL)
	var cz0: int = floori((p.z - r) / CELL)
	var cz1: int = floori((p.z + r) / CELL)
	var r2: float = r * r
	for cx in range(cx0, cx1 + 1):
		for cz in range(cz0, cz1 + 1):
			var key := Vector2i(cx, cz)
			if grid.has(key):
				for idx in grid[key]:
					var i: int = idx
					if alive[i] == 1:
						var dx: float = npos[i].x - p.x
						var dz: float = npos[i].y - p.z
						if dx * dx + dz * dz <= r2:
							out.append(i)
	return out

func _boost() -> float:
	var mask: int = int(data["found_mask"])
	var c: int = 0
	for t in range(1, 5):
		if (mask & (1 << t)) != 0:
			c += 1
	return 1.0 + 0.1 * float(c)

func _sink_area(p: Vector3, r: float) -> Dictionary:
	var ids: Array[int] = _nails_in_radius(p, r)
	var total: int = 0
	var best_rare: int = -1
	var boost: float = _boost()
	for i in ids:
		var t: int = ntype[i]
		total += maxi(1, int(round(float(NAIL_VALUE[t]) * boost)))
		if t > 0:
			var mask: int = int(data["found_mask"])
			if (mask & (1 << t)) == 0:
				data["found_mask"] = mask | (1 << t)
				best_rare = t
		_hide_nail(i)
	if ids.size() > 0:
		data["credits"] = int(data["credits"]) + total
		data["total_cleared"] = int(data["total_cleared"]) + ids.size()
		income_acc += float(total)
		_check_progress()
	return {"n": ids.size(), "credits": total, "rare": best_rare}

func _check_progress() -> void:
	var cleared: int = int(data["total_cleared"])
	for i in DECO_AT.size():
		if cleared >= int(DECO_AT[i]) and not bool(deco_built[i]):
			_build_deco(i)
			hud.flash_text("¡Decoración nueva: %s!" % str(DECO_NAMES[i]), Color(1.0, 0.9, 0.5), 44)
			_play("milestone", -4.0, 1.0)
	if alive_count <= int(float(field_n) * 0.03):
		_new_field()

func _new_field() -> void:
	data["field_level"] = int(data["field_level"]) + 1
	data["field_seed"] = (randi() % 2000000000) + 1
	data["alive"] = PackedByteArray()
	_setup_field(false)
	hud.flash_text("¡Campo limpio! Llegó un campo más grande", Color(0.6, 1.0, 0.6), 44)
	_play("milestone", 0.0, 1.0)
	_save()

# ---------------------------------------------------------------- máquinas

func _spawn_machine() -> void:
	var node := Node3D.new()
	add_child(node)
	var body_mat := _mat(Color(0.95, 0.55, 0.15), 0.6, 0.3)
	_add_box(node, Vector3(0.6, 0.4, 0.8), Vector3(0.0, 0.35, 0.0), body_mat)
	_add_cyl(node, 0.12, 0.2, Vector3(-0.3, 0.12, 0.25), _mat(Color(0.1, 0.1, 0.1), 0.9))
	_add_cyl(node, 0.12, 0.2, Vector3(0.3, 0.12, 0.25), _mat(Color(0.1, 0.1, 0.1), 0.9))
	var arm := Node3D.new()
	arm.position = Vector3(0.0, 0.6, 0.35)
	node.add_child(arm)
	_add_box(arm, Vector3(0.06, 0.06, 0.6), Vector3(0.0, 0.0, 0.3), _mat(Color(0.3, 0.3, 0.35), 0.5, 0.8))
	_add_box(arm, Vector3(0.18, 0.18, 0.12), Vector3(0.0, 0.0, 0.62), _mat(Color(0.6, 0.6, 0.65), 0.4, 0.8))
	var n: int = machines.size()
	node.position = Vector3(-1.5 + 0.7 * float(n % 6), 0.0, 5.5 + 0.9 * float(n / 6))
	machines.append({"node": node, "arm": arm, "target": Vector3.ZERO, "has": false, "t": 0.0, "retarget": randf() * 0.5})

func _machine_speed() -> float:
	return pow(1.25, float(int(data["motor"])))

func _machine_radius() -> float:
	return 0.7 + 0.12 * float(int(data["motor"]))

func _pick_target(from: Vector3) -> int:
	var best: int = -1
	var best_d: float = 1e20
	for k in 40:
		var i: int = randi() % field_n
		if alive[i] == 1:
			var d: float = Vector2(npos[i].x - from.x, npos[i].y - from.z).length_squared()
			if d < best_d:
				best_d = d
				best = i
	if best < 0:
		var start: int = randi() % field_n
		for k in 400:
			var i2: int = (start + k) % field_n
			if alive[i2] == 1:
				best = i2
				break
	return best

func _update_machines(delta: float) -> void:
	var spd: float = _machine_speed()
	for m in machines:
		var node: Node3D = m["node"]
		var arm: Node3D = m["arm"]
		if not bool(m["has"]):
			m["retarget"] = float(m["retarget"]) - delta
			if float(m["retarget"]) <= 0.0:
				m["retarget"] = 0.5
				var idx: int = _pick_target(node.position)
				if idx >= 0:
					m["target"] = Vector3(npos[idx].x, 0.0, npos[idx].y)
					m["has"] = true
			continue
		var tgt: Vector3 = m["target"]
		var to: Vector3 = tgt - node.position
		to.y = 0.0
		var dist: float = to.length()
		if dist > 0.5:
			var step: float = minf(dist, 2.2 * spd * delta)
			node.position += to / dist * step
			node.rotation.y = atan2(to.x, to.z)
			arm.rotation.x = 0.0
		else:
			m["t"] = float(m["t"]) + delta
			var period: float = 0.9 / spd
			arm.rotation.x = -absf(sin(float(m["t"]) / period * PI)) * 1.0
			if float(m["t"]) >= period:
				m["t"] = 0.0
				m["has"] = false
				var res: Dictionary = _sink_area(tgt, _machine_radius())
				if int(res["n"]) > 0 and tick_cooldown <= 0.0:
					tick_cooldown = 0.2
					_play("weak", -14.0, randf_range(1.0, 1.3))

# ---------------------------------------------------------------- entrada táctil

func _input(ev: InputEvent) -> void:
	if state != State.PLAYING:
		return
	var st := ev as InputEventScreenTouch
	if st != null:
		if st.pressed:
			_touch_down(st.index, st.position)
		else:
			_touch_up(st.index)
		return
	var sd := ev as InputEventScreenDrag
	if sd != null:
		_touch_move(sd.index, sd.position, sd.relative)

func _touch_down(idx: int, pos: Vector2) -> void:
	if hud.is_over_ui(pos):
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if pos.distance_to(hud.hit_center()) <= hud.hit_radius() * 1.2:
		if hit_id == -1:
			hit_id = idx
			hud.set_hit_pressed(true)
		return
	if pos.x < vp.x * 0.45:
		if joy_id == -1:
			joy_id = idx
			joy_origin = pos
			joy_vec = Vector2.ZERO
			hud.set_joystick(true, pos, pos)
	else:
		if look_id == -1:
			look_id = idx

func _touch_up(idx: int) -> void:
	if idx == joy_id:
		joy_id = -1
		joy_vec = Vector2.ZERO
		hud.set_joystick(false, Vector2.ZERO, Vector2.ZERO)
	if idx == look_id:
		look_id = -1
	if idx == hit_id:
		hit_id = -1
		hud.set_hit_pressed(false)

func _touch_move(idx: int, pos: Vector2, rel: Vector2) -> void:
	if idx == joy_id:
		var v: Vector2 = pos - joy_origin
		if v.length() > JOY_R:
			v = v.normalized() * JOY_R
		joy_vec = v / JOY_R
		hud.set_joystick(true, joy_origin, joy_origin + v)
	elif idx == look_id:
		yaw -= deg_to_rad(rel.x * LOOK_SENS)
		pitch = clampf(pitch - deg_to_rad(rel.y * LOOK_SENS), deg_to_rad(-80.0), deg_to_rad(50.0))
		_apply_look()

func _reset_touch() -> void:
	joy_id = -1
	look_id = -1
	hit_id = -1
	joy_vec = Vector2.ZERO
	hud.set_joystick(false, Vector2.ZERO, Vector2.ZERO)
	hud.set_hit_pressed(false)

func _apply_look() -> void:
	player.rotation.y = yaw
	cam.rotation.x = pitch

# ---------------------------------------------------------------- bucle

func _process(delta: float) -> void:
	t_global += delta
	tick_cooldown = maxf(0.0, tick_cooldown - delta)
	popup_cooldown = maxf(0.0, popup_cooldown - delta)
	if state == State.PLAYING:
		_move_player(delta)
		var hold: bool = hit_id != -1 or Input.is_physical_key_pressed(KEY_SPACE)
		if hold and not swinging:
			_try_swing()
	_update_machines(delta)
	_update_ring()

	if shake > 0.001:
		cam.h_offset = randf_range(-1.0, 1.0) * shake * 0.05
		cam.v_offset = randf_range(-1.0, 1.0) * shake * 0.05
		shake = maxf(0.0, shake - delta * 4.0)
	else:
		cam.h_offset = 0.0
		cam.v_offset = 0.0

	rate_timer += delta
	if rate_timer >= 1.0:
		rate = lerpf(rate, income_acc / rate_timer, 0.4)
		income_acc = 0.0
		rate_timer = 0.0
	status_timer += delta
	if status_timer >= 0.2:
		status_timer = 0.0
		_refresh_status()
	save_timer += delta
	if save_timer >= 10.0:
		save_timer = 0.0
		_save()

func _move_player(delta: float) -> void:
	var move: Vector2 = joy_vec
	if Input.is_physical_key_pressed(KEY_W):
		move.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		move.y += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		move.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		move.x += 1.0
	if move.length() > 1.0:
		move = move.normalized()
	var fwd: Vector3 = -player.global_transform.basis.z
	var right: Vector3 = player.global_transform.basis.x
	var dir: Vector3 = right * move.x + fwd * (-move.y)
	player.position += dir * WALK_SPEED * delta
	# límites del campo
	var flat := Vector2(player.position.x, player.position.z)
	var maxr: float = field_radius + 6.0
	if flat.length() > maxr:
		flat = flat.normalized() * maxr
	# colisión con la casa
	var hx: float = 3.1
	var hz: float = 2.6
	if absf(flat.x) < hx and absf(flat.y) < hz:
		var px: float = hx - absf(flat.x)
		var pz: float = hz - absf(flat.y)
		if px < pz:
			var sx: float = 1.0
			if flat.x < 0.0:
				sx = -1.0
			flat.x = sx * hx
		else:
			var sz: float = 1.0
			if flat.y < 0.0:
				sz = -1.0
			flat.y = sz * hz
	player.position.x = flat.x
	player.position.z = flat.y
	cam.position.y = EYE_H + sin(t_global * 9.0) * 0.03 * move.length()

func _aim_point() -> Vector3:
	var from: Vector3 = cam.global_position
	var dir: Vector3 = -cam.global_transform.basis.z
	var p: Vector3 = from + dir * REACH * 2.0
	if dir.y < -0.05:
		p = from + dir * (-from.y / dir.y)
	var base: Vector3 = player.global_position
	var flat := Vector2(p.x - base.x, p.z - base.z)
	var fwd := Vector2(-player.global_transform.basis.z.x, -player.global_transform.basis.z.z)
	if flat.length() > REACH:
		flat = flat.normalized() * REACH
	elif flat.length() < MIN_REACH:
		flat = fwd.normalized() * MIN_REACH
	return Vector3(base.x + flat.x, 0.0, base.z + flat.y)

func _tool_radius() -> float:
	return float(TOOL_RADIUS[clampi(int(data["tool"]), 0, TOOL_RADIUS.size() - 1)])

func _update_ring() -> void:
	ring.visible = state == State.PLAYING
	if not ring.visible:
		return
	var p: Vector3 = _aim_point()
	var r: float = _tool_radius()
	ring.position = Vector3(p.x, 0.03, p.z)
	ring.scale = Vector3(r, 1.0, r)

# ---------------------------------------------------------------- golpe

func _try_swing() -> void:
	if state != State.PLAYING or swinging:
		return
	swinging = true
	_animate_swing()

func _animate_swing() -> void:
	var sf: float = maxf(0.4, pow(0.88, float(int(data["arm"]))))
	_play("swoosh", -8.0, randf_range(0.9, 1.1))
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
	var p: Vector3 = _aim_point()
	var r: float = _tool_radius()
	var res: Dictionary = _sink_area(p, r)
	var n: int = int(res["n"])
	var rare: int = int(res["rare"])

	dust.global_position = p + Vector3(0.0, 0.1, 0.0)
	dust.emission_sphere_radius = maxf(0.2, r * 0.8)
	dust.restart()
	dust.emitting = true
	if n > 0:
		shake = maxf(shake, 0.4 + minf(0.6, r * 0.12))
		_play("hit", -2.0, randf_range(0.65, 0.8))
		_vibrate(25)
		if popup_cooldown <= 0.0:
			popup_cooldown = 0.08
			hud.popup_text("+%d" % int(res["credits"]), Color(1.0, 0.9, 0.4), 34)
	else:
		shake = maxf(shake, 0.15)
		_play("weak", -4.0, 0.8)
		_vibrate(8)
	if rare >= 0:
		_on_rare_found(rare, p)

	var ft := create_tween()
	ft.tween_property(cam, "fov", BASE_FOV - 3.0, 0.04)
	ft.tween_property(cam, "fov", BASE_FOV, 0.1)

func _on_rare_found(t: int, p: Vector3) -> void:
	sparks.global_position = p + Vector3(0.0, 0.2, 0.0)
	sparks.restart()
	sparks.emitting = true
	_play("perfect", 0.0, 1.0)
	_vibrate(120)
	hud.flash_text("¡Clavo %s descubierto! +10%% créditos" % str(NAIL_NAMES[t]), Color(1.0, 0.9, 0.4), 40)
	_save()

# ---------------------------------------------------------------- tienda

func _machine_cost(n: int) -> int:
	return int(150.0 * pow(1.7, float(n)))

func _fmt(n: float) -> String:
	var units: Array = ["", "K", "M", "B", "T", "Qa", "Qi"]
	var i: int = 0
	var v: float = n
	while v >= 1000.0 and i < units.size() - 1:
		v /= 1000.0
		i += 1
	if i == 0:
		return str(int(n))
	return "%.2f%s" % [v, str(units[i])]

func _shop_items() -> Array:
	var items: Array = []
	var credits: int = int(data["credits"])
	var tool_lvl: int = int(data["tool"])
	if tool_lvl < TOOL_RADIUS.size() - 1:
		var c: int = int(TOOL_COST[tool_lvl + 1])
		items.append({"id": "tool", "text": "%s (radio %.1f m) - %s créditos" % [str(TOOL_NAMES[tool_lvl + 1]), float(TOOL_RADIUS[tool_lvl + 1]), _fmt(float(c))], "enabled": credits >= c})
	else:
		items.append({"id": "none", "text": "Herramienta al máximo", "enabled": false})
	var arm: int = int(data["arm"])
	if arm < ARM_COST.size():
		var c2: int = int(ARM_COST[arm])
		items.append({"id": "arm", "text": "Brazo más rápido Nv%d - %s créditos" % [arm + 1, _fmt(float(c2))], "enabled": credits >= c2})
	else:
		items.append({"id": "none", "text": "Brazo al máximo", "enabled": false})
	var nm: int = int(data["machines"])
	if nm < MAX_MACHINES:
		var c3: int = _machine_cost(nm)
		items.append({"id": "machine", "text": "Comprar máquina #%d - %s créditos" % [nm + 1, _fmt(float(c3))], "enabled": credits >= c3})
	else:
		items.append({"id": "none", "text": "Máquinas al máximo (%d)" % MAX_MACHINES, "enabled": false})
	var motor: int = int(data["motor"])
	if motor < MOTOR_COST.size():
		var c4: int = int(MOTOR_COST[motor])
		items.append({"id": "motor", "text": "Motores de máquinas Nv%d - %s créditos" % [motor + 1, _fmt(float(c4))], "enabled": credits >= c4})
	else:
		items.append({"id": "none", "text": "Motores al máximo", "enabled": false})
	return items

func _shop_info() -> String:
	var mask: int = int(data["found_mask"])
	var s: String = "Créditos: %s\nHerramienta: %s   Máquinas: %d\n\nVitrina de clavos (cada raro suma +10%%):\n" % [_fmt(float(int(data["credits"]))), str(TOOL_NAMES[int(data["tool"])]), int(data["machines"])]
	for t in 5:
		var mark: String = "[ ]"
		var nm: String = "???"
		if (mask & (1 << t)) != 0:
			mark = "[x]"
			nm = str(NAIL_NAMES[t])
		s += "%s %s    " % [mark, nm]
	s += "\n\nDecoraciones de la casa:\n"
	for i in DECO_AT.size():
		var m2: String = "[ ]"
		if bool(deco_built[i]):
			m2 = "[x]"
		s += "%s %s (%d clavos)    " % [m2, str(DECO_NAMES[i]), int(DECO_AT[i])]
	return s

func _on_shop_open() -> void:
	if state != State.PLAYING:
		return
	state = State.SHOP
	_reset_touch()
	hud.open_shop(_shop_items(), _shop_info())

func _on_shop_close() -> void:
	hud.close_shop()
	state = State.PLAYING
	_save()

func _on_shop_buy(id: String) -> void:
	var credits: int = int(data["credits"])
	var bought: bool = false
	match id:
		"tool":
			var lvl: int = int(data["tool"])
			if lvl < TOOL_RADIUS.size() - 1:
				var c: int = int(TOOL_COST[lvl + 1])
				if credits >= c:
					data["credits"] = credits - c
					data["tool"] = lvl + 1
					_apply_hammer_skin()
					bought = true
		"arm":
			var lvl2: int = int(data["arm"])
			if lvl2 < ARM_COST.size():
				var c2: int = int(ARM_COST[lvl2])
				if credits >= c2:
					data["credits"] = credits - c2
					data["arm"] = lvl2 + 1
					bought = true
		"machine":
			var n: int = int(data["machines"])
			if n < MAX_MACHINES:
				var c3: int = _machine_cost(n)
				if credits >= c3:
					data["credits"] = credits - c3
					data["machines"] = n + 1
					_spawn_machine()
					bought = true
		"motor":
			var lvl3: int = int(data["motor"])
			if lvl3 < MOTOR_COST.size():
				var c4: int = int(MOTOR_COST[lvl3])
				if credits >= c4:
					data["credits"] = credits - c4
					data["motor"] = lvl3 + 1
					bought = true
	if bought:
		_play("buy", 0.0, 1.0)
		_save()
		hud.refresh_shop(_shop_items(), _shop_info())
		_refresh_status()

func _on_toggle_sound() -> void:
	data["sound"] = not bool(data["sound"])
	hud.set_toggle_labels(bool(data["sound"]), bool(data["vibrate"]))
	_save()

func _on_toggle_vibrate() -> void:
	data["vibrate"] = not bool(data["vibrate"])
	hud.set_toggle_labels(bool(data["sound"]), bool(data["vibrate"]))
	_save()

# ---------------------------------------------------------------- estado y guardado

func _refresh_status() -> void:
	var credits_text: String = "Créditos: %s" % _fmt(float(int(data["credits"])))
	var rate_text: String = ""
	if rate >= 0.5:
		rate_text = "+%s/s" % _fmt(rate)
	var pct: float = 100.0 * (1.0 - float(alive_count) / maxf(1.0, float(field_n)))
	var field_text: String = "Campo %d: %d%%" % [int(data["field_level"]) + 1, int(pct)]
	var boost_text: String = ""
	if _boost() > 1.0:
		boost_text = "Bonus de clavos raros: +%d%%" % int(round((_boost() - 1.0) * 100.0))
	hud.set_status(credits_text, rate_text, field_text, pct, boost_text)

func _save() -> void:
	data["alive"] = alive
	data["px"] = player.position.x
	data["pz"] = player.position.z
	data["yaw"] = yaw
	SaveData.save_data(data)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player != null and hud != null:
			_save()
