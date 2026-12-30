extends Node3D

const Sfx = preload("res://scripts/sfx.gd")
const SaveData = preload("res://scripts/save_data.gd")
const HudScript = preload("res://scripts/hud.gd")
const HouseCol = preload("res://scripts/house_collision.gd")
const SkyScript = preload("res://scripts/sky.gd")

enum State { MENU, PLAYING, SHOP }

const CELL: float = 2.0
const REACH: float = 3.2
const MIN_REACH: float = 0.9
const EYE_H: float = 1.6
const WALK_SPEED: float = 4.5
const JOY_R: float = 90.0
const BASE_FOV: float = 70.0
const REST_POS := Vector3(0.42, -0.72, -0.5)
const WIND_POS := Vector3(0.45, -0.55, -0.7)
const STRIKE_POS := Vector3(0.0, -0.5, -0.3)
const REST_ROT: float = -18.0
const MM_N: int = 24
const CHUNK: float = 12.0
const MASK_RES: int = 256
const MAX_DRONES: int = 10
const DRONE_PATH: String = "res://assets/drone.glb"
const DRONE_SCALE: float = 0.13
const ASSISTANT_PATH: String = "res://assets/assistant.glb"
const FARMHOUSE_PATH: String = "res://assets/farmhouse.glb"
const HOUSE_SCALE: float = 1.0
const CLAW_PATH: String = "res://assets/claw_hammer.glb"
const MALLET_PATH: String = "res://assets/hammer_mallet.glb"
const SHIRT_PATH: String = "res://assets/shirt_basic.glb"
const SHIRT_UNLOCK_LEVEL: int = 2
const AIKO_SWEATER_SURFACE: int = 5
const AIKO_BENCH_POS: Vector3 = Vector3(-5.36, 0.0, 2.8)
const AIKO_SEAT_Y: float = 0.94
const AIKO_HIP_H: float = 0.92
const NIGHT_SLEEP_THRESHOLD: float = 0.6
const AIKO_SAFE_R: float = 14.0
const AIKO_WP1: Vector3 = Vector3(-2.5, 0.0, 6.0)
const AIKO_WP2: Vector3 = Vector3(-2.5, 0.0, 4.3)
const AIKO_WP3: Vector3 = Vector3(-2.5, 0.0, 3.3)
const AIKO_BENCH_APPROACH: Vector3 = Vector3(-5.36, 0.0, 3.3)
const DECO_OFFSETS: Array = [Vector3(3.4, 0.0, 3.3), Vector3(-2.0, 0.0, 4.2), Vector3(-3.1, 0.0, 3.6), Vector3(4.4, 0.0, 2.5), Vector3(-4.2, 0.0, 2.5)]
const NAIL_FREE_R2: float = 110.25
const NAIL_PITCH: float = 0.17
const NAIL_DENSITY: float = 1.0 / (NAIL_PITCH * NAIL_PITCH)
const LOT_READY_FRAC: float = 0.03
const SEED_BASE_COST: int = 600
const SEED_GROWTH: float = 1.55
const GRASS_GROW_DELAY: float = 25.0
const GRASS_DENSITY: float = 1.1
const GRASS_TUFT1_PATH: String = "res://assets/grass_tuft1.glb"
const GRASS_TUFT2_PATH: String = "res://assets/grass_tuft2.glb"
const GRASS_BLADE_SHADER: String = "shader_type spatial;\nrender_mode cull_disabled;\n\nuniform vec3 color : source_color;\nuniform vec3 color2 : source_color;\nuniform sampler2D noise;\nuniform float noiseScale = 20.0;\n\nvarying vec3 worldPos;\n\nvoid vertex() {\n	worldPos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n}\n\nvoid fragment() {\n	vec3 noiseLevel = texture(noise, worldPos.xz / noiseScale).rgb;\n	ALBEDO = mix(color, color2, 1.0- UV.y) * mix(color, color2, noiseLevel.r);\n	if (!FRONT_FACING) {\n		NORMAL = -NORMAL;\n	}\n}"
const ASSISTANT_COST: Array = [15000, 60000, 250000, 1000000, 4000000, 16000000]
const GROUND_SHADER: String = "shader_type spatial;\nuniform sampler2D grass_tex : source_color, filter_linear_mipmap, repeat_enable;\nuniform sampler2D grass_n : hint_normal, filter_linear_mipmap, repeat_enable;\nuniform sampler2D sand_tex : source_color, filter_linear_mipmap, repeat_enable;\nuniform sampler2D sand_n : hint_normal, filter_linear_mipmap, repeat_enable;\nuniform sampler2D mask_tex : filter_linear, repeat_disable;\nuniform float extent = 46.0;\nuniform float tile = 0.3333;\nvarying vec3 wpos;\nvoid vertex() {\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n}\nvoid fragment() {\n\tvec2 p = wpos.xz * tile;\n\tvec3 g = texture(grass_tex, p).rgb;\n\tvec3 nrm = texture(grass_n, p).rgb;\n\tvec2 uv = (wpos.xz + vec2(extent)) / (2.0 * extent);\n\tfloat m = 0.0;\n\tif (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {\n\t\tm = texture(mask_tex, uv).r;\n\t}\n\tvec3 col = g;\n\tif (m > 0.01) {\n\t\tvec3 sd = texture(sand_tex, p * 1.3).rgb;\n\t\tvec3 sn = texture(sand_n, p * 1.3).rgb;\n\t\tvec3 sown = sd * vec3(0.55, 0.62, 0.42);\n\t\tvec3 planted = g * vec3(0.65, 1.35, 0.7);\n\t\tfloat dirt_w = clamp(m * 3.0, 0.0, 1.0) - clamp((m - 0.33) * 3.0, 0.0, 1.0);\n\t\tfloat sown_w = clamp((m - 0.33) * 3.0, 0.0, 1.0) - clamp((m - 0.66) * 3.0, 0.0, 1.0);\n\t\tfloat plant_w = clamp((m - 0.66) * 3.0, 0.0, 1.0);\n\t\tcol = mix(col, sd, dirt_w);\n\t\tcol = mix(col, sown, sown_w);\n\t\tcol = mix(col, planted, plant_w);\n\t\tnrm = mix(nrm, sn, dirt_w + sown_w);\n\t}\n\tALBEDO = col;\n\tNORMAL_MAP = nrm;\n\tROUGHNESS = 1.0;\n}\n"
const OBJ_TEXT: Array = ["Clavá 10 clavos", "Mejorá tu martillo en la TIENDA", "Clavá 100 clavos", "Comprá una aplanadora", "Descubrí un clavo raro", "Limpiá la mitad del campo", "Derrotá al Clavo Colosal", "Comprá un imán de clavos", "Plantá tu primera semilla", "Renacé por primera vez"]
const OBJ_REWARD: Array = [25, 60, 150, 300, 500, 2500, 8000, 6000, 20000, 0]
const UI_SCALES: Array = [1.0, 1.25]
const UI_NAMES: Array = ["normal", "grande"]
const NORMAL_PALETTE: Array = [Color(0.68, 0.7, 0.74), Color(0.6, 0.62, 0.66), Color(0.74, 0.76, 0.78), Color(0.55, 0.57, 0.6)]
const ROLLER_PATH: String = "res://assets/road_roller.glb"
const ROLLER_SCALE: float = 1.6
const ROLLER_YAW: float = -90.0
const ROLLER_SPIN_SIGN: float = -1.0
const ROLLER_DRUM_R: float = 0.15
const TEX_DIR: String = "res://assets/tex/"
const PINE_W: float = 2.92
const PINE_H: float = 5.0
const BUSH_W: float = 1.12
const BUSH_H: float = 1.2
const GRASS_W: float = 0.44
const GRASS_H: float = 0.45
const FLOWER_W: float = 0.19
const FLOWER_H: float = 0.7
const MOUNTAIN_SHADER: String = "shader_type spatial;\nrender_mode cull_disabled;\nuniform sampler2D rock_tex : source_color, filter_linear_mipmap, repeat_enable;\nuniform float tile = 0.04;\nuniform float snow_line = 70.0;\nvarying vec3 wpos;\nvarying vec3 wnrm;\nvoid vertex() {\n\twpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;\n\twnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);\n}\nvoid fragment() {\n\tvec3 w = abs(wnrm);\n\tw = w / (w.x + w.y + w.z);\n\tvec3 cx = texture(rock_tex, wpos.zy * tile).rgb;\n\tvec3 cy = texture(rock_tex, wpos.xz * tile).rgb;\n\tvec3 cz = texture(rock_tex, wpos.xy * tile).rgb;\n\tvec3 col = (cx * w.x + cy * w.y + cz * w.z) * 1.6;\n\tfloat low = 1.0 - smoothstep(4.0, 45.0, wpos.y);\n\tvec3 grass = vec3(0.2, 0.4, 0.14) * (0.6 + col.g);\n\tcol = mix(col, grass, low * smoothstep(0.5, 0.85, wnrm.y));\n\tfloat snow = smoothstep(snow_line, snow_line + 30.0, wpos.y + (wnrm.y - 0.6) * 25.0);\n\tcol = mix(col, vec3(0.9, 0.94, 1.0), snow);\n\tALBEDO = col;\n\tROUGHNESS = 0.92;\n}\n"

const TOOL_NAMES: Array = ["Martillo", "Mazo de madera", "Maza de hierro", "Martillo gigante", "Martillo de obra", "Martillo cósmico", "Martillo del infinito"]
const TOOL_RADIUS: Array = [0.35, 0.6, 1.0, 1.6, 2.4, 3.5, 5.0]
const TOOL_COST: Array = [0, 50, 450, 7000, 110000, 1800000, 28000000]
const ARM_COST: Array = [40, 250, 1800, 14000, 110000]
const MOTOR_COST: Array = [400, 4500, 50000, 500000, 5000000]
const MAGNET_R: Array = [0.0, 1.2, 2.0, 3.0, 4.2]
const MAGNET_COST: Array = [900, 12000, 150000, 2000000]
const MAX_MACHINES: int = 20
const NAIL_VALUE: Array = [1, 3, 10, 50, 500]
const NAIL_SCALE: Array = [1.0, 1.25, 1.5, 1.9, 2.4]
const NAIL_NAMES: Array = ["Normal", "Cobre", "Plata", "Oro", "Arcoíris"]
const NAIL_COLORS: Array = [Color(0.45, 0.4, 0.38), Color(0.9, 0.45, 0.2), Color(0.85, 0.92, 1.0), Color(1.0, 0.8, 0.1), Color(1.0, 0.3, 0.8)]
const DECO_AT: Array = [50, 300, 1500, 6000, 25000]
const DECO_NAMES: Array = ["Farol", "Macetas", "Banco", "Bandera", "Huerta"]
const HEAD_COLORS: Array = [Color(0.5, 0.5, 0.55), Color(0.6, 0.4, 0.2), Color(0.72, 0.74, 0.8), Color(0.9, 0.55, 0.25), Color(0.4, 0.8, 1.0), Color(0.7, 0.4, 1.0), Color(1.0, 0.85, 0.3)]
const SENS_VALUES: Array = [0.14, 0.22, 0.34]
const SENS_NAMES: Array = ["baja", "media", "alta"]
const ACH_NAMES: Array = ["Primeros 100 clavos", "1.000 clavos", "10.000 clavos", "100.000 clavos", "Primer clavo raro", "Vitrina completa", "5 máquinas", "20 máquinas", "Herramienta máxima", "Primera siembra", "Derrotar al Clavo Colosal", "Combo x50", "Primera estrella"]
const ACH_REWARD: Array = [100, 1000, 15000, 250000, 200, 5000, 1500, 50000, 500000, 3000, 8000, 5000, 20000]

var state: State = State.MENU
var data: Dictionary = {}
var hud
var sky_ctl

var player: Node3D
var cam: Camera3D
var hammer: Node3D
var hammer_head: Node3D
var head_mat: StandardMaterial3D
var ring: MeshInstance3D
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var spot: SpotLight3D
var yaw: float = 3.14159
var pitch: float = 0.0
var t_global: float = 0.0
var swinging: bool = false
var walk_amount: float = 0.0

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

# máquinas, decoraciones, jefe
var machines: Array = []
var roller_scene: PackedScene = null
var nature_extra: Array = []
var nails_root: Node3D
var assistant_mats: Array = []
var shots: Array = []
var house_meshes: Array = []
var house_grid: PackedByteArray = PackedByteArray()
var hammer_parts: Array = []
var claw_node: Node3D
var shot_mat: StandardMaterial3D
var ground_mat: ShaderMaterial
var mask_img: Image
var mask_tex: ImageTexture
var mask_dirty: bool = false
var mask_extent: float = 46.0
var mask_timer: float = 0.0
var nbases: Array = []
var chunk_ctr: PackedVector2Array = PackedVector2Array()
var sink_idx: PackedInt32Array = PackedInt32Array()
var sink_t: PackedFloat32Array = PackedFloat32Array()
var lot_ready_announced: bool = false
var grass_pending: Array = []
var grass_tuft_mesh: Array = []
var grass_blade_mat: ShaderMaterial
var aim_timer: float = 0.0
var aim_has_nails: bool = false
var hint_on: bool = false
var diag_timer: float = 0.0
var nail_material: StandardMaterial3D
var chunk_mms: Array = []
var nail_chunk: PackedInt32Array = PackedInt32Array()
var nail_local: PackedInt32Array = PackedInt32Array()
var mm_counts: PackedInt32Array = PackedInt32Array()
var mm_cell_of: PackedInt32Array = PackedInt32Array()
var gfx_level: int = 1
var fps_timer: float = 0.0
var fps_warm: float = 0.0
var low_count: int = 0
var high_count: int = 0
var auto_lowered: bool = false
var deco_built: Array = [false, false, false, false, false]
var deco_lights: Array = []
var colossus_node: Node3D
var colossus_pos: Vector3 = Vector3.ZERO
var colossus_max: int = 12
var vitrina_mats: Array = []
var glass_mat: StandardMaterial3D
var porch_light: OmniLight3D
var cloud_mat: StandardMaterial3D
var clouds_root: Node3D
var grass_mi: MultiMeshInstance3D
var flowers_mi: MultiMeshInstance3D
var rain_fx: GPUParticles3D

# economía / eventos
var income_acc: float = 0.0
var machine_acc: float = 0.0
var rate: float = 0.0
var mrate_s: float = 0.0
var rate_timer: float = 0.0
var status_timer: float = 0.0
var save_timer: float = 0.0
var mm_cells_timer: float = 2.5
var mm_dyn_timer: float = 0.0
var tick_cooldown: float = 0.0
var popup_cooldown: float = 0.0
var magnet_timer: float = 0.0
var combo: int = 0
var combo_timer: float = 0.0
var golden_t: float = 0.0
var event_timer: float = 200.0
var bird_timer: float = 6.0
var step_timer: float = 0.0
var rebirth_confirm: bool = false
var offline_text: String = ""

# efectos / audio
var dust: GPUParticles3D
var sparks: GPUParticles3D
var players: Array[AudioStreamPlayer] = []
var player_idx: int = 0
var streams: Dictionary = {}
var wind_p: AudioStreamPlayer
var rain_p: AudioStreamPlayer
var cricket_p: AudioStreamPlayer
var music_p: AudioStreamPlayer
var shake: float = 0.0

# ---------------------------------------------------------------- inicio

func _ready() -> void:
	randomize()
	data = SaveData.load_data()
	if int(data["field_seed"]) == 0:
		data["field_seed"] = (randi() % 2000000000) + 1
	_build_audio()
	if ResourceLoader.exists(ROLLER_PATH):
		var rres: Resource = load(ROLLER_PATH)
		if rres is PackedScene:
			roller_scene = rres
	_build_world()
	_load_house_grid()
	_build_player()
	_build_fx()
	nail_mesh = _load_nail_mesh()
	_build_grass_blades()
	_setup_field(true)
	for lv in int(data["field_level"]):
		_spawn_grass_patch(_lot_inner_radius(lv), _lot_inner_radius(lv + 1), lv * 7919 + 1)
	_spawn_colossus()
	hud = HudScript.new()
	add_child(hud)
	hud.start_pressed.connect(_on_start)
	hud.shop_pressed.connect(_on_shop_open)
	hud.shop_closed.connect(_on_shop_close)
	hud.settings_pressed.connect(_on_settings_open)
	hud.settings_closed.connect(_on_settings_close)
	hud.shop_buy.connect(_on_shop_buy)
	hud.toggle_sound.connect(_on_toggle_sound)
	hud.toggle_vibrate.connect(_on_toggle_vibrate)
	hud.toggle_music.connect(_on_toggle_music)
	hud.cycle_sens.connect(_on_cycle_sens)
	hud.toggle_quality.connect(_on_toggle_quality)
	hud.toggle_auto.connect(_on_toggle_auto)
	hud.toggle_battery.connect(_on_toggle_battery)
	hud.toggle_diag.connect(_on_toggle_diag)
	hud.cycle_ui.connect(_on_cycle_ui)
	hud.plant_pressed.connect(_on_plant_pressed)
	_apply_hammer_skin()
	for i in int(data["machines"]):
		_spawn_machine(0)
	for i in int(data["drones"]):
		_spawn_machine(1)
	if int(data["assistant"]) > 0:
		_spawn_machine(2)
	for i in DECO_AT.size():
		if int(data["total_cleared"]) >= int(DECO_AT[i]):
			_build_deco(i)
	_update_vitrina()
	player.position = Vector3(float(data["px"]), 0.0, float(data["pz"]))
	if _house_blocked(player.position.x, player.position.z):
		player.position = Vector3(0.0, 0.0, 8.0)
	yaw = float(data["yaw"])
	_apply_look()
	_apply_quality()
	_apply_ui_scale()
	_apply_battery()
	DisplayServer.screen_set_keep_on(true)
	get_tree().root.size_changed.connect(_apply_safe_area)
	hud.set_diag_visible(bool(data["diag"]))
	_update_toggle_labels()
	_compute_offline()
	_update_minimap_cells()
	_refresh_status()
	state = State.MENU
	var info: String = "Caminá con el joystick (izquierda).\nMirá arrastrando el dedo a la derecha.\nMantené GOLPE para clavar los clavos.\nGanás créditos: mejorá herramientas, comprá aplanadoras y drones."
	if int(data["total_cleared"]) > 0:
		info = "Progreso guardado: %d clavos clavados\n\n" % int(data["total_cleared"]) + info
	if offline_text != "":
		info = offline_text + "\n\n" + info
	hud.show_menu(info)

func _on_start() -> void:
	hud.hide_menu()
	state = State.PLAYING
	hud.flash_text("¡Hay clavos por todos lados!", Color(1.0, 0.9, 0.5), 44)
	if int(data["total_cleared"]) < 20:
		hint_on = true
		hud.set_hint("Joystick: caminar   |   Arrastrá a la derecha: mirar   |   GOLPE: clavar")

func _compute_offline() -> void:
	var last: int = int(data["last_time"])
	var now: int = int(Time.get_unix_time_from_system())
	mrate_s = float(data["mrate"])
	if last > 0 and now > last and int(data["machines"]) > 0:
		var elapsed: float = minf(float(now - last), 14400.0)
		if elapsed > 60.0 and mrate_s > 0.5:
			var earned: int = int(mrate_s * elapsed * 0.5)
			if earned > 0:
				data["credits"] = int(data["credits"]) + earned
				offline_text = "Mientras no estabas, tus aplanadoras ganaron %s créditos" % _fmt(float(earned))

# ---------------------------------------------------------------- audio

func _make_loop_player(stream: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -80.0
	add_child(p)
	p.play()
	return p

func _build_audio() -> void:
	streams = {
		"hit": Sfx.hit(),
		"weak": Sfx.weak(),
		"swoosh": Sfx.swoosh(),
		"perfect": Sfx.perfect(),
		"step": Sfx.footstep(),
		"chirp0": Sfx.chirp(0),
		"chirp1": Sfx.chirp(1),
		"chirp2": Sfx.chirp(2),
		"done": Sfx.chime(PackedFloat32Array([660.0, 880.0, 1100.0])),
		"milestone": Sfx.chime(PackedFloat32Array([523.0, 659.0, 784.0, 1046.0, 1318.0]), 0.1),
		"buy": Sfx.chime(PackedFloat32Array([880.0, 1320.0]), 0.07),
	}
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	wind_p = _make_loop_player(Sfx.loop_noise(0.985, 3.0, 3, 6.0))
	rain_p = _make_loop_player(Sfx.loop_noise(0.55, 2.0, 5, 1.2))
	cricket_p = _make_loop_player(Sfx.crickets())
	music_p = _make_loop_player(Sfx.music())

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

func _update_ambience(delta: float) -> void:
	var snd: bool = bool(data["sound"])
	var rain: float = float(sky_ctl.rain)
	var night: float = float(sky_ctl.night)
	if not snd:
		wind_p.volume_db = -80.0
		rain_p.volume_db = -80.0
		cricket_p.volume_db = -80.0
		music_p.volume_db = -80.0
		return
	wind_p.volume_db = lerpf(-36.0, -22.0, rain)
	if rain > 0.05:
		rain_p.volume_db = lerpf(-34.0, -14.0, rain)
	else:
		rain_p.volume_db = -80.0
	cricket_p.volume_db = lerpf(-80.0, -30.0, clampf(night * (1.0 - rain) * 1.4, 0.0, 1.0))
	if bool(data["music"]):
		music_p.volume_db = -19.0
	else:
		music_p.volume_db = -80.0
	bird_timer -= delta
	if bird_timer <= 0.0:
		bird_timer = randf_range(4.0, 11.0)
		if night < 0.4 and rain < 0.3:
			_play("chirp%d" % randi_range(0, 2), -17.0, randf_range(0.9, 1.25))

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
	var sky_res := Sky.new()
	sky_res.sky_material = sky_mat
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky_res
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	sky_res.set("radiance_size", 0)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.fog_enabled = true
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	add_child(sun)
	moon = DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.shadow_enabled = false
	add_child(moon)

	sky_ctl = SkyScript.new()
	add_child(sky_ctl)
	sky_ctl.setup(sun, moon, sky_mat, e, float(data["time_of_day"]))

	# suelo
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900.0, 900.0)
	ground.mesh = pm
	var gsh := Shader.new()
	gsh.code = GROUND_SHADER
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = gsh
	var g_tex: Texture2D = _load_tex("ground_grass.jpg")
	if g_tex == null:
		g_tex = _make_ground_texture()
	ground_mat.set_shader_parameter("grass_tex", g_tex)
	var g_n: Texture2D = _load_tex("ground_grass_n.png")
	if g_n == null:
		g_n = _flat_tex(Color(0.5, 0.5, 1.0))
	ground_mat.set_shader_parameter("grass_n", g_n)
	var s_tex: Texture2D = _load_tex("ground_sand.jpg")
	if s_tex == null:
		s_tex = _flat_tex(Color(0.76, 0.68, 0.45))
	ground_mat.set_shader_parameter("sand_tex", s_tex)
	var s_n: Texture2D = _load_tex("ground_sand_n.png")
	if s_n == null:
		s_n = _flat_tex(Color(0.5, 0.5, 1.0))
	ground_mat.set_shader_parameter("sand_n", s_n)
	mask_img = Image.create(MASK_RES, MASK_RES, false, Image.FORMAT_R8)
	mask_img.fill(Color(0.0, 0.0, 0.0))
	mask_tex = ImageTexture.create_from_image(mask_img)
	ground_mat.set_shader_parameter("mask_tex", mask_tex)
	ground_mat.set_shader_parameter("extent", 46.0)
	ground.material_override = ground_mat
	add_child(ground)

	_build_house()
	if _load_tex("pine.png") != null:
		_build_pines()
	else:
		_build_trees()
	_build_scenery()
	_build_vitrina()
	_build_nature()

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
	house_meshes = []
	if ResourceLoader.exists(FARMHOUSE_PATH):
		var res: Resource = load(FARMHOUSE_PATH)
		if res is PackedScene:
			var inst: Node3D = (res as PackedScene).instantiate() as Node3D
			if inst != null:
				inst.scale = Vector3.ONE * HOUSE_SCALE
				add_child(inst)
				var meshes: Array = []
				_collect_meshes(inst, meshes)
				glass_mat = null
				for mo in meshes:
					var mi: MeshInstance3D = mo
					house_meshes.append(mi)
					for k in mi.mesh.get_surface_count():
						var mt: StandardMaterial3D = mi.get_active_material(k) as StandardMaterial3D
						if mt == null:
							continue
						var nm: String = mt.resource_name
						mt.metallic = minf(mt.metallic, 0.3)
						if nm.contains("window_glass"):
							mt.emission_enabled = true
							mt.emission = Color(0.95, 0.85, 0.55)
							mt.emission_energy_multiplier = 0.4
							glass_mat = mt
						elif nm.contains("trim_white"):
							mt.albedo_color = Color(0.92, 0.91, 0.87)
							mt.roughness = 0.75
						elif nm.contains("lamp_glow"):
							mt.emission_enabled = true
							mt.emission = Color(1.0, 0.8, 0.4)
							mt.emission_energy_multiplier = 2.0
				_add_house_occluder(meshes)
				if glass_mat == null:
					glass_mat = _mat(Color(0.6, 0.8, 1.0), 0.2)
					glass_mat.emission_enabled = true
				porch_light = OmniLight3D.new()
				porch_light.position = Vector3(-2.0, 2.8, 3.6)
				porch_light.light_color = Color(1.0, 0.85, 0.55)
				porch_light.light_energy = 0.0
				porch_light.omni_range = 9.0
				add_child(porch_light)
				return
	_build_house_simple()

# Le avisamos al motor que el cuerpo solido de la casa (paredes del body
# principal) tapa todo lo que queda detras: asi deja de dibujar el campo
# y el pasto que estan del otro lado mientras no se puedan ver. Es una
# caja conservadora (bastante mas chica que el edificio entero) para no
# arriesgarnos a tapar algo que si deberia verse por una ventana o el
# porche abierto.
func _add_house_occluder(meshes: Array) -> void:
	var solid: Array = []
	for mo in meshes:
		var mi: MeshInstance3D = mo
		for k in mi.mesh.get_surface_count():
			var mt: StandardMaterial3D = mi.get_active_material(k) as StandardMaterial3D
			if mt != null and mt.resource_name.contains("body_pbr"):
				solid.append(mi)
				break
	if solid.is_empty():
		return
	var box_aabb: AABB = (solid[0] as MeshInstance3D).global_transform * (solid[0] as MeshInstance3D).get_aabb()
	for k in range(1, solid.size()):
		var mi2: MeshInstance3D = solid[k]
		box_aabb = box_aabb.merge(mi2.global_transform * mi2.get_aabb())
	var margin: Vector3 = box_aabb.size * 0.2
	box_aabb = box_aabb.grow_individual(-margin.x, -margin.y * 0.5, -margin.z, -margin.x, -margin.y * 0.5, -margin.z)
	if box_aabb.size.x <= 0.3 or box_aabb.size.y <= 0.3 or box_aabb.size.z <= 0.3:
		return
	var occ := OccluderInstance3D.new()
	var box := BoxOccluder3D.new()
	box.size = box_aabb.size
	occ.occluder = box
	occ.position = box_aabb.position + box_aabb.size * 0.5
	add_child(occ)

func _build_house_simple() -> void:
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
	glass_mat = _mat(Color(0.6, 0.8, 1.0), 0.2)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(0.95, 0.85, 0.55)
	glass_mat.emission_energy_multiplier = 0.4
	_add_box(house, Vector3(0.8, 0.8, 0.1), Vector3(-1.5, 1.5, 2.03), glass_mat)
	_add_box(house, Vector3(0.8, 0.8, 0.1), Vector3(1.5, 1.5, 2.03), glass_mat)
	_add_box(house, Vector3(0.6, 1.4, 0.6), Vector3(1.6, 3.4, -0.8), _mat(Color(0.5, 0.4, 0.35), 0.9))
	_add_box(house, Vector3(1.6, 0.05, 3.0), Vector3(0.0, 0.03, 3.6), _mat(Color(0.5, 0.38, 0.25), 1.0))
	porch_light = OmniLight3D.new()
	porch_light.position = Vector3(0.0, 2.4, 2.8)
	porch_light.light_color = Color(1.0, 0.85, 0.55)
	porch_light.light_energy = 0.0
	porch_light.omni_range = 8.0
	add_child(porch_light)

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

func _scatter_multimesh(mesh: Mesh, count: int, seed_v: int, r_min: float, r_max: float, y_off: float, scale_min: float, scale_max: float, palette: Array) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var a: float = rng.randf() * TAU
		var r: float = sqrt(lerpf(r_min * r_min, r_max * r_max, rng.randf()))
		var sc: float = rng.randf_range(scale_min, scale_max)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, y_off * sc, sin(a) * r)))
		var col: Color = palette[rng.randi() % palette.size()]
		mm.set_instance_color(i, col.darkened(rng.randf_range(0.0, 0.2)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _build_scenery() -> void:
	if _load_tex("grass.png") == null:
		var tuft := CylinderMesh.new()
		tuft.top_radius = 0.0
		tuft.bottom_radius = 0.05
		tuft.height = 0.35
		tuft.radial_segments = 4
		tuft.rings = 1
		grass_mi = _scatter_multimesh(tuft, 2500, 11, 5.0, 50.0, 0.17, 0.7, 1.4, [Color(0.25, 0.6, 0.2), Color(0.3, 0.7, 0.25), Color(0.2, 0.5, 0.18)])
		var flower := SphereMesh.new()
		flower.radius = 0.07
		flower.height = 0.14
		flower.radial_segments = 6
		flower.rings = 3
		flowers_mi = _scatter_multimesh(flower, 500, 13, 5.0, 50.0, 1.8, 0.8, 1.3, [Color(1.0, 0.9, 0.2), Color(1.0, 0.4, 0.5), Color(0.9, 0.9, 1.0), Color(0.7, 0.4, 1.0)])

	# nubes
	clouds_root = Node3D.new()
	add_child(clouds_root)
	cloud_mat = StandardMaterial3D.new()
	cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_mat.albedo_color = Color(1, 1, 1)
	var cm := SphereMesh.new()
	cm.radius = 1.0
	cm.height = 2.0
	cm.radial_segments = 10
	cm.rings = 5
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in 14:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(30.0, 110.0)
		var cl := MeshInstance3D.new()
		cl.mesh = cm
		cl.material_override = cloud_mat
		cl.position = Vector3(cos(a) * r, rng.randf_range(55.0, 85.0), sin(a) * r)
		cl.scale = Vector3(rng.randf_range(10.0, 22.0), rng.randf_range(2.0, 4.0), rng.randf_range(6.0, 12.0))
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clouds_root.add_child(cl)

func _load_tex(file_name: String) -> Texture2D:
	var path: String = TEX_DIR + file_name
	if ResourceLoader.exists(path):
		var r: Resource = load(path)
		if r is Texture2D:
			return r
	return null

func _make_cards_mesh(w: float, h: float, planes: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	for k in planes:
		var q := QuadMesh.new()
		q.size = Vector2(w, h)
		var ang: float = PI * float(k) / float(planes)
		st.append_from(q, 0, Transform3D(Basis(Vector3.UP, ang), Vector3(0.0, h * 0.5, 0.0)))
	var mesh: ArrayMesh = st.commit()
	return mesh

func _card_material(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	return m

func _scatter_cards(mesh: Mesh, tex: Texture2D, count: int, seed_v: int, r_min: float, r_max: float, s_min: float, s_max: float, palette: Array) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var a: float = rng.randf() * TAU
		var r: float = sqrt(lerpf(r_min * r_min, r_max * r_max, rng.randf()))
		var sc: float = rng.randf_range(s_min, s_max)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, 0.0, sin(a) * r)))
		var col: Color = palette[rng.randi() % palette.size()]
		mm.set_instance_color(i, col)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _card_material(tex)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _build_pines() -> void:
	var tex: Texture2D = _load_tex("pine.png")
	var mesh: ArrayMesh = _make_cards_mesh(PINE_W, PINE_H, 3)
	_scatter_cards(mesh, tex, 130, 99, 92.0, 135.0, 0.9, 1.9, [Color(1.0, 1.0, 1.0), Color(0.85, 0.95, 0.85), Color(0.7, 0.85, 0.7), Color(0.9, 1.0, 0.8)])

func _build_nature() -> void:
	var rock_tex: Texture2D = _load_tex("rock.png")
	if rock_tex != null:
		_build_mountains(rock_tex)
		_build_rocks(rock_tex)
	var gt: Texture2D = _load_tex("grass.png")
	if gt != null:
		var gmesh: ArrayMesh = _make_cards_mesh(GRASS_W, GRASS_H, 2)
		var greens: Array = [Color(1.0, 1.0, 1.0), Color(0.85, 1.0, 0.8), Color(1.0, 1.0, 0.8), Color(0.8, 0.9, 0.8)]
		grass_mi = _scatter_cards(gmesh, gt, 1200, 11, 5.0, 50.0, 0.6, 1.0, greens)
		nature_extra.append(_scatter_cards(gmesh, gt, 2600, 12, 88.0, 130.0, 1.4, 2.6, greens))
	var ft: Texture2D = _load_tex("flower.png")
	if ft != null:
		var fmesh: ArrayMesh = _make_cards_mesh(FLOWER_W, FLOWER_H, 2)
		var tints: Array = [Color(1.0, 1.0, 1.0), Color(1.0, 0.85, 0.95), Color(0.9, 0.95, 1.0), Color(1.0, 1.0, 0.9)]
		flowers_mi = _scatter_cards(fmesh, ft, 450, 13, 6.0, 50.0, 0.8, 1.2, tints)
		nature_extra.append(_scatter_cards(fmesh, ft, 600, 14, 88.0, 128.0, 1.2, 2.2, tints))
	var bt: Texture2D = _load_tex("bush.png")
	if bt != null:
		var bmesh: ArrayMesh = _make_cards_mesh(BUSH_W, BUSH_H, 2)
		var bush_cols: Array = [Color(1.0, 1.0, 1.0), Color(0.8, 0.95, 0.75), Color(0.9, 0.9, 0.7)]
		nature_extra.append(_scatter_cards(bmesh, bt, 170, 17, 90.0, 130.0, 1.0, 2.0, bush_cols))

func _add_tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3) -> void:
	var c: Vector3 = (p1 - p0).cross(p2 - p0)
	var q1: Vector3 = p1
	var q2: Vector3 = p2
	if c.y > 0.0:
		q1 = p2
		q2 = p1
		c = -c
	var nrm: Vector3 = (-c).normalized()
	st.set_normal(nrm)
	st.add_vertex(p0)
	st.set_normal(nrm)
	st.add_vertex(q1)
	st.set_normal(nrm)
	st.add_vertex(q2)

func _build_mountains(tex: Texture2D) -> void:
	var n_ang: int = 160
	var n_rad: int = 26
	var r0: float = 140.0
	var r1: float = 360.0
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.011
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 4
	var rows: Array = []
	for j in n_rad + 1:
		var row := PackedVector3Array()
		var t: float = float(j) / float(n_rad)
		var r: float = lerpf(r0, r1, t)
		var env: float = smoothstep(0.0, 0.8, t)
		for i in n_ang + 1:
			var ang: float = TAU * float(i) / float(n_ang)
			var x: float = cos(ang) * r
			var z: float = sin(ang) * r
			var nv: float = clampf(noise.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
			row.append(Vector3(x, pow(nv, 1.5) * 190.0 * env, z))
		rows.append(row)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n_rad:
		var ra: PackedVector3Array = rows[j]
		var rb: PackedVector3Array = rows[j + 1]
		for i in n_ang:
			var a: Vector3 = ra[i]
			var b: Vector3 = ra[i + 1]
			var c: Vector3 = rb[i]
			var d: Vector3 = rb[i + 1]
			_add_tri(st, a, c, b)
			_add_tri(st, b, c, d)
	var mesh: ArrayMesh = st.commit()
	var sh := Shader.new()
	sh.code = MOUNTAIN_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("rock_tex", tex)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = sm
	mi.position = Vector3(0.0, -0.3, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _make_rock_mesh(seed_v: int) -> ArrayMesh:
	var sph := SphereMesh.new()
	sph.radius = 1.0
	sph.height = 2.0
	sph.radial_segments = 12
	sph.rings = 7
	var arrays: Array = sph.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idxs: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 1.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in idxs:
		var v: Vector3 = verts[k]
		var n: float = noise.get_noise_3dv(v * 2.0)
		var dv: Vector3 = v * (1.0 + 0.38 * n)
		dv.y *= 0.75
		st.add_vertex(dv)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	return mesh

func _build_rocks(tex: Texture2D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.3, 0.3, 0.3)
	m.roughness = 0.95
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for v in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _make_rock_mesh(31 + v)
		var count: int = 45
		mm.instance_count = count
		for i in count:
			var a: float = rng.randf() * TAU
			var r: float = rng.randf_range(100.0, 138.0)
			var sc: float = rng.randf_range(1.5, 5.5)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * rng.randf_range(0.7, 1.1), sc))
			mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, -0.15 * sc, sin(a) * r)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		nature_extra.append(mi)

func _build_vitrina() -> void:
	var root := Node3D.new()
	root.position = Vector3(3.0, 0.0, 7.8)
	root.rotation_degrees = Vector3(0.0, -25.0, 0.0)
	add_child(root)
	_add_box(root, Vector3(1.5, 0.8, 0.5), Vector3(0.0, 0.4, 0.0), _mat(Color(0.45, 0.3, 0.17), 0.8))
	var glass := _mat(Color(0.7, 0.9, 1.0, 0.25), 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_add_box(root, Vector3(1.5, 0.9, 0.5), Vector3(0.0, 1.25, 0.0), glass)
	for t in 5:
		var m := _mat(Color(0.12, 0.12, 0.12), 0.5, 0.6)
		_add_cyl(root, 0.03 + 0.008 * float(t), 0.5, Vector3(-0.56 + 0.28 * float(t), 1.05, 0.0), m)
		vitrina_mats.append(m)

func _update_vitrina() -> void:
	var mask: int = int(data["found_mask"])
	for t in vitrina_mats.size():
		var m: StandardMaterial3D = vitrina_mats[t]
		if (mask & (1 << t)) != 0:
			var col: Color = NAIL_COLORS[t]
			if t == 4:
				col = Color(1.0, 0.3, 0.8)
			m.albedo_color = col
			m.emission_enabled = true
			m.emission = col
			m.emission_energy_multiplier = 0.5
		else:
			m.albedo_color = Color(0.12, 0.12, 0.12)
			m.emission_enabled = false

func _build_deco(i: int) -> void:
	if bool(deco_built[i]):
		return
	deco_built[i] = true
	var root := Node3D.new()
	root.position = DECO_OFFSETS[i]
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
			l.light_energy = 0.3
			l.omni_range = 6.0
			root.add_child(l)
			deco_lights.append(l)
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
	cam.far = 900.0
	cam.position = Vector3(0.0, EYE_H, 0.0)
	player.add_child(cam)
	cam.make_current()

	spot = SpotLight3D.new()
	spot.spot_range = 16.0
	spot.spot_angle = 40.0
	spot.light_energy = 0.0
	spot.light_color = Color(1.0, 0.95, 0.8)
	cam.add_child(spot)

	hammer = Node3D.new()
	hammer.position = REST_POS
	hammer.rotation_degrees = Vector3(REST_ROT, 0.0, -6.0)
	cam.add_child(hammer)
	var wood_mat := _mat(Color(0.5, 0.31, 0.14), 0.7)
	hammer_parts.append(_add_box(hammer, Vector3(0.09, 1.0, 0.09), Vector3(0.0, 0.5, 0.0), wood_mat))
	hammer_parts.append(_add_box(hammer, Vector3(0.115, 0.32, 0.115), Vector3(0.0, 0.14, 0.0), _mat(Color(0.12, 0.12, 0.14), 0.9)))
	claw_node = _attach_claw_model(hammer, 3.3, 0)
	_no_clip(hammer)
	hammer_head = Node3D.new()
	hammer_head.position = Vector3(0.0, 1.0, 0.0)
	hammer.add_child(hammer_head)
	head_mat = _mat(Color(0.5, 0.5, 0.55), 0.3, 0.85)
	head_mat.no_depth_test = true
	head_mat.render_priority = 10

func _build_head(lvl: int) -> void:
	for c in hammer_head.get_children():
		c.queue_free()
	var use_claw: bool = lvl == 0 and claw_node != null
	if claw_node != null:
		claw_node.visible = use_claw
	for hp in hammer_parts:
		var hn: Node3D = hp
		hn.visible = not use_claw
	hammer_head.visible = not use_claw
	var wood := _mat(Color(0.55, 0.36, 0.18), 0.8)
	match lvl:
		0:
			_add_box(hammer_head, Vector3(0.22, 0.2, 0.34), Vector3(0.0, 0.0, -0.02), head_mat)
			var face := _add_cyl(hammer_head, 0.115, 0.06, Vector3(0.0, 0.0, -0.2), head_mat)
			face.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var claw := _add_box(hammer_head, Vector3(0.1, 0.09, 0.3), Vector3(0.0, -0.02, 0.3), head_mat)
			claw.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
		1:
			if ResourceLoader.exists(MALLET_PATH):
				var mres: Resource = load(MALLET_PATH)
				if mres is PackedScene:
					var mholder := Node3D.new()
					mholder.rotation_degrees = Vector3(0.0, 0.0, 90.0)
					mholder.scale = Vector3.ONE * 2.6
					mholder.position = Vector3(0.0, -0.08, 0.0)
					hammer_head.add_child(mholder)
					mholder.add_child((mres as PackedScene).instantiate())
				else:
					_build_mallet_boxes(wood)
			else:
				_build_mallet_boxes(wood)
		2:
			_add_box(hammer_head, Vector3(0.26, 0.24, 0.5), Vector3.ZERO, head_mat)
			for sz2 in [-0.26, 0.26]:
				var plate := _add_cyl(hammer_head, 0.13, 0.05, Vector3(0.0, 0.0, float(sz2)), head_mat)
				plate.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		3:
			_add_box(hammer_head, Vector3(0.32, 0.3, 0.62), Vector3.ZERO, head_mat)
			_add_box(hammer_head, Vector3(0.36, 0.34, 0.08), Vector3(0.0, 0.0, -0.2), wood)
			_add_box(hammer_head, Vector3(0.36, 0.34, 0.08), Vector3(0.0, 0.0, 0.2), wood)
		4:
			var drum := _add_cyl(hammer_head, 0.2, 0.58, Vector3.ZERO, head_mat)
			drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			for sz3 in [-0.2, 0.2]:
				var ringm := _add_cyl(hammer_head, 0.215, 0.05, Vector3(0.0, 0.0, float(sz3)), wood)
				ringm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		5:
			_add_box(hammer_head, Vector3(0.3, 0.3, 0.6), Vector3.ZERO, head_mat)
			var core_mat := _mat(Color(0.7, 0.4, 1.0), 0.2)
			core_mat.emission_enabled = true
			core_mat.emission = Color(0.7, 0.4, 1.0)
			core_mat.emission_energy_multiplier = 2.5
			_add_sphere(hammer_head, 0.16, Vector3(0.0, 0.2, 0.0), core_mat)
		_:
			_add_box(hammer_head, Vector3(0.36, 0.34, 0.66), Vector3.ZERO, head_mat)
			var gold_mat := _mat(Color(1.0, 0.85, 0.3), 0.2, 0.9)
			gold_mat.emission_enabled = true
			gold_mat.emission = Color(1.0, 0.8, 0.2)
			gold_mat.emission_energy_multiplier = 1.5
			_add_box(hammer_head, Vector3(0.4, 0.1, 0.5), Vector3(0.0, 0.22, 0.0), gold_mat)

func _build_mallet_boxes(wood: StandardMaterial3D) -> void:
	var mallet := _add_cyl(hammer_head, 0.14, 0.44, Vector3.ZERO, wood)
	mallet.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	for sz in [-0.17, 0.17]:
		var band := _add_cyl(hammer_head, 0.15, 0.04, Vector3(0.0, 0.0, float(sz)), head_mat)
		band.rotation_degrees = Vector3(90.0, 0.0, 0.0)

func _apply_hammer_skin() -> void:
	var lvl: int = clampi(int(data["tool"]), 0, TOOL_RADIUS.size() - 1)
	head_mat.albedo_color = HEAD_COLORS[lvl]
	head_mat.emission_enabled = lvl >= 4
	head_mat.emission = HEAD_COLORS[lvl]
	head_mat.emission_energy_multiplier = 1.0
	hammer_head.scale = Vector3.ONE * (1.0 + 0.1 * float(lvl))
	_build_head(lvl)
	_no_clip(hammer)

func _build_fx() -> void:
	dust = _make_particles(Color(0.55, 0.45, 0.3), 18, 3.0, 0.07, 9.0, false)
	sparks = _make_particles(Color(1.0, 0.85, 0.4), 22, 5.0, 0.04, 8.0, true)
	rain_fx = GPUParticles3D.new()
	rain_fx.emitting = false
	rain_fx.amount = 450
	rain_fx.lifetime = 0.75
	rain_fx.local_coords = false
	var rpm := ParticleProcessMaterial.new()
	rpm.direction = Vector3(0.0, -1.0, 0.0)
	rpm.spread = 2.0
	rpm.initial_velocity_min = 11.0
	rpm.initial_velocity_max = 13.0
	rpm.gravity = Vector3.ZERO
	rpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	rpm.emission_box_extents = Vector3(10.0, 0.1, 10.0)
	rain_fx.process_material = rpm
	var rmesh := BoxMesh.new()
	rmesh.size = Vector3(0.012, 0.5, 0.012)
	rain_fx.draw_pass_1 = rmesh
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.8, 0.9, 1.0, 0.5)
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_fx.material_override = rmat
	rain_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain_fx.position = Vector3(0.0, 9.0, 0.0)
	player.add_child(rain_fx)

func _make_particles(col: Color, amount: int, speed: float, size: float, grav: float, glow: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.6
	p.explosiveness = 1.0
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 60.0
	pm.initial_velocity_min = speed * 0.4
	pm.initial_velocity_max = speed
	pm.gravity = Vector3(0.0, -grav, 0.0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3
	p.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(size, size, size)
	p.draw_pass_1 = bm
	var m := _mat(col, 0.7)
	if glow:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 3.0
	p.material_override = m
	add_child(p)
	return p

func _gfx_text() -> String:
	var mode: int = int(data["gfx_mode"])
	var names: Array = ["bajos", "medios", "altos"]
	if mode == 3:
		return "automáticos (%s)" % str(names[gfx_level])
	return str(names[mode])

func _apply_quality() -> void:
	var mode: int = int(data["gfx_mode"])
	if mode != 3:
		gfx_level = mode
	var vp: Viewport = get_viewport()
	match gfx_level:
		2:
			sun.shadow_enabled = true
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0
		1:
			sun.shadow_enabled = true
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.85
		_:
			sun.shadow_enabled = false
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.scaling_3d_scale = 0.7
	for hm in house_meshes:
		var hmi: MeshInstance3D = hm
		if gfx_level >= 1:
			hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		else:
			hmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if grass_mi != null:
		grass_mi.visible = gfx_level >= 1
	if flowers_mi != null:
		flowers_mi.visible = gfx_level >= 1
	for nd in nature_extra:
		var n3: Node3D = nd
		n3.visible = gfx_level >= 2

func _auto_quality(delta: float) -> void:
	if state != State.PLAYING or int(data["gfx_mode"]) != 3:
		return
	fps_timer += delta
	if fps_timer < 1.0:
		return
	fps_timer = 0.0
	fps_warm += 1.0
	if fps_warm < 6.0:
		return
	var fps: float = float(Engine.get_frames_per_second())
	if fps < 30.0:
		low_count += 1
		high_count = 0
	elif fps >= 56.0:
		high_count += 1
		low_count = 0
	else:
		low_count = 0
		high_count = 0
	if low_count >= 4 and gfx_level > 0:
		gfx_level -= 1
		low_count = 0
		auto_lowered = true
		_apply_quality()
		_update_toggle_labels()
		hud.flash_text("Gráficos ajustados para que corra más fluido", Color(0.8, 1.0, 0.8), 36)
	elif high_count >= 25 and gfx_level < 2 and not auto_lowered:
		gfx_level += 1
		high_count = 0
		_apply_quality()
		_update_toggle_labels()

func _update_toggle_labels() -> void:
	hud.set_toggle_labels(bool(data["sound"]), bool(data["vibrate"]), bool(data["music"]), str(SENS_NAMES[int(data["sens"])]), _gfx_text())
	hud.set_toggle2(bool(data["auto_hit"]), bool(data["battery"]), bool(data["diag"]), str(UI_NAMES[int(data["ui"])]))

func _aim_has_nails() -> bool:
	return _nails_in_radius(_aim_point(), _tool_radius()).size() > 0

func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		hud.apply_safe_area(0.0, 0.0, 0.0, 0.0)
		return
	var win: Vector2i = DisplayServer.window_get_size()
	var sa: Rect2i = DisplayServer.get_display_safe_area()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if win.x <= 0 or win.y <= 0:
		return
	var sx: float = vp.x / float(win.x)
	var sy: float = vp.y / float(win.y)
	var l: float = maxf(0.0, float(sa.position.x)) * sx
	var t: float = maxf(0.0, float(sa.position.y)) * sy
	var r: float = maxf(0.0, float(win.x - sa.end.x)) * sx
	var b: float = maxf(0.0, float(win.y - sa.end.y)) * sy
	hud.apply_safe_area(l, t, r, b)

func _apply_ui_scale() -> void:
	get_window().content_scale_factor = float(UI_SCALES[int(data["ui"])])
	_apply_safe_area()

func _apply_battery() -> void:
	if bool(data["battery"]):
		Engine.max_fps = 30
	else:
		Engine.max_fps = 0

func _ri(const_name: String) -> int:
	return ClassDB.class_get_integer_constant("RenderingServer", const_name)

func _update_diag(delta: float) -> void:
	if not bool(data["diag"]):
		return
	diag_timer -= delta
	if diag_timer > 0.0:
		return
	diag_timer = 0.5
	var fps: int = int(Engine.get_frames_per_second())
	var ms: float = 1000.0 / maxf(1.0, float(fps))
	var dc: int = int(RenderingServer.get_rendering_info(_ri("RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME")))
	var prim: int = int(RenderingServer.get_rendering_info(_ri("RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME")))
	var vmem: float = float(RenderingServer.get_rendering_info(_ri("RENDERING_INFO_VIDEO_MEM_USED"))) / 1048576.0
	hud.set_diag("FPS %d (%.1f ms) | dibujos %d | triángulos %d | video %.0f MB | gráficos %s | clavos %d" % [fps, ms, dc, prim, vmem, _gfx_text(), alive_count])

func _on_toggle_auto() -> void:
	data["auto_hit"] = not bool(data["auto_hit"])
	_update_toggle_labels()
	_save()

func _on_toggle_battery() -> void:
	data["battery"] = not bool(data["battery"])
	_apply_battery()
	_update_toggle_labels()
	_save()

func _on_toggle_diag() -> void:
	data["diag"] = not bool(data["diag"])
	hud.set_diag_visible(bool(data["diag"]))
	_update_toggle_labels()
	_save()

func _on_cycle_ui() -> void:
	data["ui"] = (int(data["ui"]) + 1) % UI_SCALES.size()
	_apply_ui_scale()
	_update_toggle_labels()
	_save()

# ---------------------------------------------------------------- campo de clavos

func _add_tri_oriented(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, n0: Vector3, n1: Vector3, n2: Vector3, c0: Color, c1: Color, c2: Color) -> void:
	var cr: Vector3 = (p1 - p0).cross(p2 - p0)
	var q1: Vector3 = p1
	var q2: Vector3 = p2
	var m1: Vector3 = n1
	var m2: Vector3 = n2
	var k1: Color = c1
	var k2: Color = c2
	if cr.dot(n0 + n1 + n2) > 0.0:
		q1 = p2
		q2 = p1
		m1 = n2
		m2 = n1
		k1 = c2
		k2 = c1
	st.set_color(c0)
	st.set_normal(n0)
	st.add_vertex(p0)
	st.set_color(k1)
	st.set_normal(m1)
	st.add_vertex(q1)
	st.set_color(k2)
	st.set_normal(m2)
	st.add_vertex(q2)

func _make_nail_mesh() -> ArrayMesh:
	# Clavo derecho, con vástago fino y una cabeza ancha y chata encima,
	# como en la referencia: nada de curvas raras, solo anillos simples.
	var segs: int = 6
	var shaft_r: float = 0.017
	var head_r: float = 0.078
	var shaft_top: float = 0.31
	var head_bottom: float = 0.316
	var head_top: float = 0.336
	var shaft_col := Color(0.8, 0.8, 0.82)
	var head_col := Color(0.86, 0.86, 0.88)

	var dirs: PackedVector3Array = PackedVector3Array()
	for j in segs:
		var ang: float = TAU * float(j) / float(segs)
		dirs.append(Vector3(cos(ang), 0.0, sin(ang)))
	var ring0 := PackedVector3Array()
	var ring1 := PackedVector3Array()
	var ring2 := PackedVector3Array()
	var ring3 := PackedVector3Array()
	for j in segs:
		ring0.append(Vector3(dirs[j].x * shaft_r, 0.0, dirs[j].z * shaft_r))
		ring1.append(Vector3(dirs[j].x * shaft_r, shaft_top, dirs[j].z * shaft_r))
		ring2.append(Vector3(dirs[j].x * head_r, head_bottom, dirs[j].z * head_r))
		ring3.append(Vector3(dirs[j].x * head_r, head_top, dirs[j].z * head_r))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in segs:
		var j2: int = (j + 1) % segs
		# vástago: normales radiales
		_add_tri_oriented(st, ring0[j], ring1[j], ring0[j2], dirs[j], dirs[j], dirs[j2], shaft_col, shaft_col, shaft_col)
		_add_tri_oriented(st, ring1[j], ring1[j2], ring0[j2], dirs[j], dirs[j2], dirs[j2], shaft_col, shaft_col, shaft_col)
		# base de la cabeza: casi plana, mira hacia abajo
		_add_tri_oriented(st, ring1[j], ring2[j], ring1[j2], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, shaft_col, head_col, shaft_col)
		_add_tri_oriented(st, ring1[j2], ring2[j], ring2[j2], Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, shaft_col, head_col, head_col)
		# canto de la cabeza: normales radiales
		_add_tri_oriented(st, ring2[j], ring3[j], ring2[j2], dirs[j], dirs[j], dirs[j2], head_col, head_col, head_col)
		_add_tri_oriented(st, ring3[j], ring3[j2], ring2[j2], dirs[j], dirs[j2], dirs[j2], head_col, head_col, head_col)
	for j in range(1, segs - 1):
		_add_tri_oriented(st, ring3[0], ring3[j], ring3[j + 1], Vector3.UP, Vector3.UP, Vector3.UP, head_col, head_col, head_col)
	var mesh: ArrayMesh = st.commit()
	return mesh

func _setup_field(first: bool) -> void:
	var level: int = int(data["field_level"])
	var inner_r: float = _lot_inner_radius(level)
	var target_n: int = mini(42000 + 9000 * level, 95000)
	field_radius = sqrt(inner_r * inner_r + float(target_n) * NAIL_PITCH * NAIL_PITCH / PI)
	sink_idx = PackedInt32Array()
	sink_t = PackedFloat32Array()
	lot_ready_announced = false
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data["field_seed"])

	# Grilla de clavos pegados unos a otros (como Billion Nails), en vez de
	# esparcirlos al azar: recorremos filas y columnas separadas por
	# NAIL_PITCH, con una pequeña variación para que no se vea robótico,
	# y nos quedamos con los puntos dentro del anillo de ESTE lote
	# (de inner_r a field_radius): la tierra de adentro ya es tuya y no
	# vuelve a tener clavos.
	# Generamos por anillos concéntricos (no por un cuadrado que cubra todo
	# el campo acumulado): así el costo de cada lote nuevo queda limitado al
	# tamaño de ESE lote, sin importar cuántos lotes lleves plantados.
	var pts: Array = []
	var rr: float = inner_r + NAIL_PITCH * 0.5
	while rr <= field_radius:
		var ring_off: float = rng.randf() * TAU
		var count_on_ring: int = maxi(3, int(round(TAU * rr / NAIL_PITCH)))
		for k in count_on_ring:
			var ang: float = ring_off + TAU * float(k) / float(count_on_ring)
			var jr: float = rr + rng.randf_range(-0.3, 0.3) * NAIL_PITCH
			var px: float = sin(ang) * jr + rng.randf_range(-0.25, 0.25) * NAIL_PITCH
			var pz: float = cos(ang) * jr + rng.randf_range(-0.25, 0.25) * NAIL_PITCH
			pts.append(Vector2(px, pz))
		rr += NAIL_PITCH
	var n: int = pts.size()
	field_n = n
	npos = PackedVector2Array()
	npos.resize(n)
	ntype = PackedByteArray()
	ntype.resize(n)
	alive = PackedByteArray()
	alive.resize(n)
	nail_chunk = PackedInt32Array()
	nail_chunk.resize(n)
	nail_local = PackedInt32Array()
	nail_local.resize(n)
	mm_cell_of = PackedInt32Array()
	mm_cell_of.resize(n)
	mm_counts = PackedInt32Array()
	mm_counts.resize(MM_N * MM_N)
	grid.clear()
	var bases: Array = []
	var cols := PackedColorArray()
	cols.resize(n)
	var chunk_ids: Dictionary = {}
	var chunk_counts := PackedInt32Array()
	var chunk_centers := PackedVector2Array()
	var extent: float = field_radius + 6.0
	var cell_size: float = extent * 2.0 / float(MM_N)
	if first:
		var restored: bool = false
		var mz: String = str(data.get("mask_z", ""))
		if mz != "":
			var raw: PackedByteArray = Marshalls.base64_to_raw(mz)
			var dec: PackedByteArray = raw.decompress(MASK_RES * MASK_RES, FileAccess.COMPRESSION_DEFLATE)
			if dec.size() == MASK_RES * MASK_RES:
				mask_img = Image.create_from_data(MASK_RES, MASK_RES, false, Image.FORMAT_R8, dec)
				restored = true
		if not restored:
			mask_img.fill(Color(0.0, 0.0, 0.0))
	elif extent > mask_extent:
		_regrow_mask(mask_extent, extent)
	else:
		mask_img.fill(Color(0.0, 0.0, 0.0))
	mask_tex = ImageTexture.create_from_image(mask_img)
	ground_mat.set_shader_parameter("mask_tex", mask_tex)
	mask_extent = extent
	ground_mat.set_shader_parameter("extent", extent)
	mask_dirty = false

	for i in n:
		var pos: Vector2 = pts[i]
		var r: float = pos.length()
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
		var tilt: float = rng.randf_range(0.0, 0.12)
		var yw: float = rng.randf() * TAU
		var sc: float = float(NAIL_SCALE[t]) * rng.randf_range(0.85, 1.1)
		var hgt: float = rng.randf_range(1.0, 1.4)
		var b: Basis = Basis(Vector3.UP, yw) * Basis(Vector3.RIGHT, tilt) * Basis.from_scale(Vector3(sc, sc * hgt, sc))
		bases.append(b)
		var col: Color = NAIL_COLORS[t]
		if t == 4:
			col = Color.from_hsv(rng.randf(), 0.75, 1.0)
		elif t == 0:
			col = NORMAL_PALETTE[rng.randi() % NORMAL_PALETTE.size()]
			col = col.darkened(rng.randf_range(0.0, 0.1))
		cols[i] = col
		npos[i] = pos
		ntype[i] = t
		alive[i] = 1
		var key := Vector2i(floori(pos.x / CELL), floori(pos.y / CELL))
		if not grid.has(key):
			grid[key] = []
		grid[key].append(i)
		# trozo (chunk) de la grilla de dibujo
		var ck := Vector2i(floori(pos.x / CHUNK), floori(pos.y / CHUNK))
		var cidx: int = 0
		if chunk_ids.has(ck):
			cidx = chunk_ids[ck]
		else:
			cidx = chunk_counts.size()
			chunk_ids[ck] = cidx
			chunk_counts.append(0)
			chunk_centers.append(Vector2((float(ck.x) + 0.5) * CHUNK, (float(ck.y) + 0.5) * CHUNK))
		nail_chunk[i] = cidx
		nail_local[i] = chunk_counts[cidx]
		chunk_counts[cidx] += 1
		# celda del minimapa
		var mcx: int = clampi(int((pos.x + extent) / cell_size), 0, MM_N - 1)
		var mcz: int = clampi(int((pos.y + extent) / cell_size), 0, MM_N - 1)
		mm_cell_of[i] = mcz * MM_N + mcx
		mm_counts[mcz * MM_N + mcx] += 1

	nbases = bases
	chunk_ctr = chunk_centers
	if nail_material == null:
		nail_material = StandardMaterial3D.new()
		nail_material.vertex_color_use_as_albedo = true
		nail_material.roughness = 0.5
		nail_material.metallic = 0.0
	if nails_root != null:
		nails_root.queue_free()
	nails_root = Node3D.new()
	add_child(nails_root)
	chunk_mms = []
	for c in chunk_counts.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = nail_mesh
		mm.instance_count = chunk_counts[c]
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = nail_material
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 135.0
		mi.position = Vector3(chunk_centers[c].x, 0.0, chunk_centers[c].y)
		nails_root.add_child(mi)
		chunk_mms.append(mm)
	for i in n:
		var c2: int = nail_chunk[i]
		var mm2: MultiMesh = chunk_mms[c2]
		var bb: Basis = bases[i]
		var local := Vector3(npos[i].x - chunk_centers[c2].x, 0.0, npos[i].y - chunk_centers[c2].y)
		mm2.set_instance_transform(nail_local[i], Transform3D(bb, local))
		mm2.set_instance_color(nail_local[i], cols[i])

	alive_count = n
	if first:
		var saved: PackedByteArray = _load_alive(n)
		if saved.size() == n:
			for i in n:
				if saved[i] == 0:
					alive[i] = 0
					alive_count -= 1
					mm_counts[mm_cell_of[i]] -= 1
					_hide_nail_instant(i)
					_mark_cleared(npos[i].x, npos[i].y, 0.7)
	for m in machines:
		m["has"] = false

func _lot_inner_radius(level: int) -> float:
	var inner: float = sqrt(NAIL_FREE_R2)
	for lv in level:
		var n: int = mini(42000 + 9000 * lv, 95000)
		inner = sqrt(inner * inner + float(n) * NAIL_PITCH * NAIL_PITCH / PI)
	return inner

func _regrow_mask(old_extent: float, new_extent: float) -> void:
	var scale: float = old_extent / new_extent
	var new_size: int = clampi(int(round(float(MASK_RES) * scale)), 1, MASK_RES)
	var scaled: Image = mask_img.duplicate() as Image
	scaled.resize(new_size, new_size, Image.INTERPOLATE_BILINEAR)
	var fresh := Image.create(MASK_RES, MASK_RES, false, Image.FORMAT_R8)
	fresh.fill(Color(0.0, 0.0, 0.0))
	var off: int = int((MASK_RES - new_size) / 2)
	fresh.blit_rect(scaled, Rect2i(0, 0, new_size, new_size), Vector2i(off, off))
	mask_img = fresh

func _mark_ring_value(inner: float, outer: float, value: float) -> void:
	var e2: float = mask_extent * 2.0
	var center_px: float = mask_extent / e2 * float(MASK_RES)
	var inner_px: float = inner / e2 * float(MASK_RES)
	var outer_px: float = outer / e2 * float(MASK_RES)
	for py in MASK_RES:
		var dy: float = float(py) + 0.5 - center_px
		for px in MASK_RES:
			var dx: float = float(px) + 0.5 - center_px
			var d: float = sqrt(dx * dx + dy * dy)
			if d >= inner_px - 1.0 and d <= outer_px + 1.0:
				mask_img.set_pixel(px, py, Color(value, value, value))
	mask_dirty = true

func _load_mesh_glb(path: String) -> ArrayMesh:
	if not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if not (res is PackedScene):
		return null
	var inst: Node = (res as PackedScene).instantiate()
	var mi: MeshInstance3D = _find_mesh_instance(inst)
	var mesh: ArrayMesh = null
	if mi != null and mi.mesh is ArrayMesh:
		mesh = mi.mesh
	inst.free()
	return mesh

func _make_fallback_blade_mesh() -> ArrayMesh:
	var hw: float = 0.022
	var hw_top: float = 0.006
	var h: float = 0.3
	var lean: float = 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads: Array = [
		[Vector3(-hw, 0.0, 0.0), Vector3(hw, 0.0, 0.0), Vector3(hw_top + lean, h, 0.0), Vector3(-hw_top + lean, h, 0.0)],
		[Vector3(0.0, 0.0, -hw), Vector3(0.0, 0.0, hw), Vector3(lean, h, hw_top), Vector3(lean, h, -hw_top)],
	]
	for q in quads:
		var n: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
		st.set_uv(Vector2(0.0, 0.0))
		st.set_normal(n)
		st.add_vertex(q[0])
		st.set_uv(Vector2(1.0, 0.0))
		st.set_normal(n)
		st.add_vertex(q[1])
		st.set_uv(Vector2(1.0, 1.0))
		st.set_normal(n)
		st.add_vertex(q[2])
		st.set_uv(Vector2(0.0, 0.0))
		st.set_normal(n)
		st.add_vertex(q[0])
		st.set_uv(Vector2(1.0, 1.0))
		st.set_normal(n)
		st.add_vertex(q[2])
		st.set_uv(Vector2(0.0, 1.0))
		st.set_normal(n)
		st.add_vertex(q[3])
	var mesh: ArrayMesh = st.commit()
	return mesh

func _make_noise_tex(size: int, seed_v: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_R8)
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 0.05
	for y in size:
		for x in size:
			var v: float = noise.get_noise_2d(float(x), float(y)) * 0.5 + 0.5
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)

func _build_grass_blades() -> void:
	grass_tuft_mesh = []
	var m1: ArrayMesh = _load_mesh_glb(GRASS_TUFT1_PATH)
	var m2: ArrayMesh = _load_mesh_glb(GRASS_TUFT2_PATH)
	if m1 != null:
		grass_tuft_mesh.append(m1)
	if m2 != null:
		grass_tuft_mesh.append(m2)
	if grass_tuft_mesh.is_empty():
		grass_tuft_mesh.append(_make_fallback_blade_mesh())
	var sh := Shader.new()
	sh.code = GRASS_BLADE_SHADER
	grass_blade_mat = ShaderMaterial.new()
	grass_blade_mat.shader = sh
	grass_blade_mat.set_shader_parameter("color", Color(0.12, 0.35, 0.1))
	grass_blade_mat.set_shader_parameter("color2", Color(0.55, 0.75, 0.25))
	grass_blade_mat.set_shader_parameter("noise", _make_noise_tex(128, 71))
	grass_blade_mat.set_shader_parameter("noiseScale", 20.0)

func _spawn_grass_patch(inner: float, outer: float, seed_v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var area: float = PI * (outer * outer - inner * inner)
	var total: int = clampi(int(area * GRASS_DENSITY), 20, 4000)
	var per_mesh: Array = []
	for k in grass_tuft_mesh.size():
		per_mesh.append([])
	for i in total:
		var a: float = rng.randf() * TAU
		var r: float = sqrt(lerpf(inner * inner, outer * outer, rng.randf()))
		var sc: float = rng.randf_range(0.8, 1.3)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc, sc))
		var t := Transform3D(b, Vector3(cos(a) * r, 0.0, sin(a) * r))
		var mk: int = rng.randi() % grass_tuft_mesh.size()
		per_mesh[mk].append(t)
	for k in grass_tuft_mesh.size():
		var xforms: Array = per_mesh[k]
		if xforms.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = grass_tuft_mesh[k]
		mm.instance_count = xforms.size()
		for i in xforms.size():
			mm.set_instance_transform(i, xforms[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = grass_blade_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 70.0
		add_child(mi)
		nature_extra.append(mi)

func _hide_nail(i: int) -> void:
	if alive[i] == 1:
		alive_count -= 1
		mm_counts[mm_cell_of[i]] -= 1
	alive[i] = 0
	if sink_idx.size() < 300:
		sink_idx.append(i)
		sink_t.append(0.0)
	else:
		_hide_nail_instant(i)

func _hide_nail_instant(i: int) -> void:
	var mm: MultiMesh = chunk_mms[nail_chunk[i]]
	mm.set_instance_transform(nail_local[i], Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))

func _update_grass_pending() -> void:
	var k: int = 0
	while k < grass_pending.size():
		var gp: Dictionary = grass_pending[k]
		if t_global >= float(gp["at"]):
			_spawn_grass_patch(float(gp["inner"]), float(gp["outer"]), int(gp["seed"]))
			grass_pending.remove_at(k)
		else:
			k += 1

func _update_sinks(delta: float) -> void:
	var k: int = 0
	while k < sink_idx.size():
		var i: int = sink_idx[k]
		var t: float = sink_t[k] + delta * 4.0
		if t >= 1.0:
			_hide_nail_instant(i)
			sink_idx.remove_at(k)
			sink_t.remove_at(k)
		else:
			sink_t[k] = t
			var c: int = nail_chunk[i]
			var mm: MultiMesh = chunk_mms[c]
			var bb: Basis = nbases[i]
			var depth: float = 1.1 * bb.get_scale().y * t * t
			var local := Vector3(npos[i].x - chunk_ctr[c].x, -depth, npos[i].y - chunk_ctr[c].y)
			mm.set_instance_transform(nail_local[i], Transform3D(bb, local))
			k += 1

func _mark_cleared(x: float, z: float, r: float) -> void:
	var e2: float = mask_extent * 2.0
	var cx: float = (x + mask_extent) / e2 * float(MASK_RES)
	var cy: float = (z + mask_extent) / e2 * float(MASK_RES)
	var rp: float = r / e2 * float(MASK_RES)
	var y0: int = maxi(0, int(floor(cy - rp)))
	var y1: int = mini(MASK_RES - 1, int(ceil(cy + rp)))
	for py in range(y0, y1 + 1):
		var dy: float = float(py) + 0.5 - cy
		var hw: float = sqrt(maxf(0.0, rp * rp - dy * dy))
		var x0: int = maxi(0, int(floor(cx - hw)))
		var x1: int = mini(MASK_RES - 1, int(ceil(cx + hw)))
		if x1 >= x0:
			mask_img.fill_rect(Rect2i(x0, py, x1 - x0 + 1, 1), Color(0.333, 0.333, 0.333))
	mask_dirty = true

func _update_mask(delta: float) -> void:
	mask_timer += delta
	if mask_dirty and mask_timer >= 0.25:
		mask_timer = 0.0
		mask_dirty = false
		mask_tex.update(mask_img)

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

func _credit_mult() -> float:
	var m: float = _boost() * (1.0 + 0.25 * float(int(data["stars"])))
	if golden_t > 0.0:
		m *= 2.0
	return m

# src: 0 = jugador, 1 = máquina, 2 = imán
func _sink_area(p: Vector3, r: float, src: int) -> Dictionary:
	var ids: Array[int] = _nails_in_radius(p, r)
	var total: int = 0
	var best_rare: int = -1
	var mult: float = _credit_mult()
	if src == 0:
		mult *= 1.0 + 0.02 * float(mini(combo, 50))
	for i in ids:
		var t: int = ntype[i]
		total += maxi(1, int(round(float(NAIL_VALUE[t]) * mult)))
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
		_mark_cleared(p.x, p.z, r * 1.05)
		if src != 0:
			machine_acc += float(total)
		if best_rare >= 0:
			_announce_rare(best_rare, p)
		_check_progress()
	return {"n": ids.size(), "credits": total}

func _announce_rare(t: int, p: Vector3) -> void:
	sparks.global_position = p + Vector3(0.0, 0.2, 0.0)
	sparks.restart()
	sparks.emitting = true
	_play("perfect", 0.0, 1.0)
	_vibrate(120)
	_update_vitrina()
	hud.flash_text("¡Clavo %s descubierto! +10%% créditos" % str(NAIL_NAMES[t]), Color(1.0, 0.9, 0.4), 40)
	_save()

func _check_progress() -> void:
	var cleared: int = int(data["total_cleared"])
	for i in DECO_AT.size():
		if cleared >= int(DECO_AT[i]) and not bool(deco_built[i]):
			_build_deco(i)
			hud.flash_text("¡Decoración nueva: %s!" % str(DECO_NAMES[i]), Color(1.0, 0.9, 0.5), 44)
			_play("milestone", -4.0, 1.0)
	if alive_count <= int(float(field_n) * LOT_READY_FRAC) and not lot_ready_announced:
		lot_ready_announced = true
		if int(data["seeds"]) >= 1:
			hud.flash_text("¡Lote casi listo! Sembrá tu semilla", Color(0.6, 1.0, 0.6), 42)
		else:
			hud.flash_text("¡Lote casi listo! Comprá una semilla en la tienda", Color(0.6, 1.0, 0.6), 42)

func _can_sow() -> bool:
	return int(data["seeds"]) >= 1 and alive_count <= int(float(field_n) * LOT_READY_FRAC) and not bool(data["sown"])

func _do_sow() -> void:
	if not _can_sow():
		return
	var mult: float = _credit_mult()
	for i in field_n:
		if alive[i] == 1:
			var val: int = maxi(1, int(round(float(NAIL_VALUE[ntype[i]]) * mult)))
			data["credits"] = int(data["credits"]) + val
			data["total_cleared"] = int(data["total_cleared"]) + 1
			_hide_nail(i)
	var level: int = int(data["field_level"])
	_mark_ring_value(_lot_inner_radius(level), field_radius, 0.66)
	data["seeds"] = int(data["seeds"]) - 1
	data["sown"] = true
	_check_progress()
	hud.flash_text("¡Sembraste! Ahora regá para que crezca", Color(0.7, 0.9, 1.0), 42)
	_play("milestone", -2.0, 1.2)
	_save()

func _can_water() -> bool:
	return bool(data["sown"])

func _do_water() -> void:
	if not _can_water():
		return
	var level: int = int(data["field_level"])
	_mark_ring_value(_lot_inner_radius(level), field_radius, 1.0)
	grass_pending.append({"inner": _lot_inner_radius(level), "outer": field_radius, "seed": int(data["field_seed"]) ^ 555, "at": t_global + GRASS_GROW_DELAY})
	data["sown"] = false
	data["fields_cleared"] = int(data["fields_cleared"]) + 1
	data["field_level"] = level + 1
	data["field_seed"] = (randi() % 2000000000) + 1
	data["colossus_hp"] = -2
	data["alive"] = PackedByteArray()
	_setup_field(false)
	_spawn_colossus()
	_update_minimap_cells()
	hud.flash_text("¡Tu granja creció! Se abrió tierra nueva más allá", Color(0.6, 1.0, 0.6), 44)
	_play("milestone", 0.0, 1.0)
	_save()

# ---------------------------------------------------------------- jefe: Clavo Colosal

func _spawn_colossus() -> void:
	if colossus_node != null:
		colossus_node.queue_free()
		colossus_node = null
	var level: int = int(data["field_level"])
	colossus_max = 12 + 4 * level
	var hp: int = int(data["colossus_hp"])
	if hp == -2:
		hp = colossus_max
		data["colossus_hp"] = hp
	if hp <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(data["field_seed"]) ^ 7777
	var a: float = rng.randf() * TAU
	var r: float = field_radius * rng.randf_range(0.6, 0.9)
	colossus_pos = Vector3(cos(a) * r, 0.0, sin(a) * r)
	var n := Node3D.new()
	n.position = colossus_pos
	add_child(n)
	var shaft_mat := _mat(Color(0.5, 0.2, 0.8), 0.3, 0.8)
	shaft_mat.emission_enabled = true
	shaft_mat.emission = Color(0.5, 0.2, 0.9)
	shaft_mat.emission_energy_multiplier = 0.6
	var body := Node3D.new()
	body.rotation_degrees = Vector3(0.0, 0.0, 18.0)
	n.add_child(body)
	_add_cyl(body, 0.14, 2.4, Vector3(0.0, 1.2, 0.0), shaft_mat)
	_add_cyl(body, 0.45, 0.12, Vector3(0.0, 2.46, 0.0), shaft_mat)
	var beacon := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.3
	bc.bottom_radius = 0.3
	bc.height = 80.0
	bc.radial_segments = 8
	beacon.mesh = bc
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.7, 0.3, 1.0, 0.22)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beacon.material_override = bm
	beacon.position = Vector3(0.0, 40.0, 0.0)
	beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beacon)
	colossus_node = n

func _hit_colossus(p: Vector3) -> void:
	if colossus_node == null:
		return
	var d: float = Vector2(p.x - colossus_pos.x, p.z - colossus_pos.z).length()
	if d > _tool_radius() + 1.0:
		return
	var dmg: int = 1 + int(data["tool"])
	var hp: int = int(data["colossus_hp"]) - dmg
	sparks.global_position = colossus_pos + Vector3(0.0, 1.5, 0.0)
	sparks.restart()
	sparks.emitting = true
	if hp <= 0:
		_defeat_colossus()
	else:
		data["colossus_hp"] = hp
		shake = maxf(shake, 0.7)
		_play("perfect", -4.0, 0.7)
		hud.popup_text("Colosal: %d%%" % int(100.0 * float(hp) / float(colossus_max)), Color(0.8, 0.4, 1.0), 38)

func _defeat_colossus() -> void:
	data["colossus_hp"] = -1
	data["colossus_kills"] = int(data["colossus_kills"]) + 1
	var reward: int = int(3000.0 * float(1 + int(data["field_level"])) * _credit_mult())
	data["credits"] = int(data["credits"]) + reward
	hud.flash_text("¡Clavo Colosal derrotado! +%s" % _fmt(float(reward)), Color(0.85, 0.5, 1.0), 46)
	colossus_node.queue_free()
	colossus_node = null
	_play("milestone", 0.0, 0.9)
	_vibrate(300)
	shake = 1.5
	_save()

# ---------------------------------------------------------------- máquinas

func _build_drone_model(body: Node3D, rotors: Array) -> void:
	if ResourceLoader.exists(DRONE_PATH):
		var dres: Resource = load(DRONE_PATH)
		if dres is PackedScene:
			var holder := Node3D.new()
			holder.scale = Vector3.ONE * DRONE_SCALE
			body.add_child(holder)
			holder.add_child((dres as PackedScene).instantiate())
			var glow := _mat(Color(0.3, 0.9, 1.0))
			glow.emission_enabled = true
			glow.emission = Color(0.3, 0.9, 1.0)
			glow.emission_energy_multiplier = 3.0
			_add_sphere(body, 0.05, Vector3(-0.16, -0.18, -0.1), glow)
			_add_sphere(body, 0.05, Vector3(0.16, -0.18, -0.1), glow)
			return
	var shell := _mat(Color(0.2, 0.55, 0.9), 0.4, 0.3)
	var dark := _mat(Color(0.12, 0.12, 0.14), 0.6, 0.4)
	_add_box(body, Vector3(0.5, 0.16, 0.5), Vector3.ZERO, shell)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var ax: float = float(sx)
			var az: float = float(sz)
			var arm := _add_box(body, Vector3(0.5, 0.04, 0.05), Vector3(ax * 0.28, 0.02, az * 0.28), dark)
			arm.rotation_degrees = Vector3(0.0, 45.0 * ax * az, 0.0)
			var pivot := Node3D.new()
			pivot.position = Vector3(ax * 0.5, 0.1, az * 0.5)
			body.add_child(pivot)
			_add_box(pivot, Vector3(0.42, 0.012, 0.06), Vector3.ZERO, dark)
			rotors.append(pivot)
	_add_cyl(body, 0.03, 0.4, Vector3(0.0, -0.28, 0.0), _mat(Color(0.5, 0.31, 0.14), 0.8))
	_add_box(body, Vector3(0.22, 0.12, 0.16), Vector3(0.0, -0.5, 0.0), _mat(Color(0.6, 0.6, 0.66), 0.4, 0.8))

# kind: 0 = aplanadora, 1 = dron martillador, 2 = asistente Aiko
func _spawn_machine(kind: int = 0) -> void:
	var node := Node3D.new()
	add_child(node)
	var body := Node3D.new()
	node.add_child(body)
	var drums: Array = []
	var rotors: Array = []
	var extra: Dictionary = {"hammer": null, "skel": null, "bones": {}, "pose": {}}
	var n: int = 0
	for mo in machines:
		if int(mo["kind"]) == kind:
			n += 1
	if kind == 2:
		_build_assistant_model(body, extra)
		node.position = Vector3(1.8, 0.0, 6.9)
	elif kind == 1:
		_build_drone_model(body, rotors)
		node.position = Vector3(-2.0 + 0.8 * float(n % 6), 2.6, 6.8 + 0.8 * float(n / 6))
	else:
		if roller_scene != null:
			var holder := Node3D.new()
			holder.rotation_degrees = Vector3(0.0, ROLLER_YAW, 0.0)
			holder.scale = Vector3.ONE * ROLLER_SCALE
			body.add_child(holder)
			var inst: Node = roller_scene.instantiate()
			holder.add_child(inst)
			for nm in ["DrumFront", "DrumRear"]:
				var dn: Node3D = inst.find_child(nm, true, false) as Node3D
				if dn != null:
					drums.append(dn)
		else:
			var body_mat := _mat(Color(0.95, 0.55, 0.15), 0.6, 0.3)
			_add_box(body, Vector3(0.6, 0.4, 0.8), Vector3(0.0, 0.35, 0.0), body_mat)
			_add_cyl(body, 0.12, 0.2, Vector3(-0.3, 0.12, 0.25), _mat(Color(0.1, 0.1, 0.1), 0.9))
			_add_cyl(body, 0.12, 0.2, Vector3(0.3, 0.12, 0.25), _mat(Color(0.1, 0.1, 0.1), 0.9))
		node.position = Vector3(-2.4 + 1.6 * float(n % 4), 0.0, 8.2 + 1.5 * float(n / 4))
	machines.append({"node": node, "arm": body, "drums": drums, "rotors": rotors, "hammer": extra["hammer"], "skel": extra["skel"], "bones": extra["bones"], "pose": extra["pose"], "phase": 0.0, "side": 0, "sphase": 0, "kind": kind, "target": Vector3.ZERO, "has": false, "t": 0.0, "retarget": randf() * 0.5})

func _collect_meshes(n: Node, out: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null:
		out.append(mi)
	for c in n.get_children():
		_collect_meshes(c, out)

# Martillo de uña del modelo. mode 0 = en primera persona (mango +Y, cara hacia -Z),
# mode 1 = en la mano de Aiko (mango +Z, cara hacia -Y).
func _attach_claw_model(parent: Node3D, sc: float, mode: int) -> Node3D:
	if not ResourceLoader.exists(CLAW_PATH):
		return null
	var res: Resource = load(CLAW_PATH)
	if not (res is PackedScene):
		return null
	var inst: Node3D = (res as PackedScene).instantiate() as Node3D
	if inst == null:
		return null
	var bs: Basis
	var org: Vector3
	if mode == 0:
		bs = Basis(Vector3(0.0, 1.0, 0.0) * sc, Vector3(1.0, 0.0, 0.0) * sc, Vector3(0.0, 0.0, -1.0) * sc)
		org = Vector3(-0.015 * sc, 0.166 * sc, 0.0)
	else:
		bs = Basis(Vector3(0.0, 0.0, 1.0) * sc, Vector3(-1.0, 0.0, 0.0) * sc, Vector3(0.0, -1.0, 0.0) * sc)
		org = Vector3(0.015 * sc, 0.0, 0.166 * sc)
	inst.transform = Transform3D(bs, org)
	parent.add_child(inst)
	var meshes: Array = []
	_collect_meshes(inst, meshes)
	for mo in meshes:
		var mi: MeshInstance3D = mo
		for k in mi.mesh.get_surface_count():
			var mt: StandardMaterial3D = mi.get_active_material(k) as StandardMaterial3D
			if mt != null:
				mt.metallic = 0.3
	_no_clip(inst)
	return inst

func _flat_tex(c: Color) -> ImageTexture:
	var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
	img.fill(c)
	return ImageTexture.create_from_image(img)

func _no_clip(n: Node) -> void:
	var mi := n as MeshInstance3D
	if mi != null:
		for k in mi.mesh.get_surface_count():
			var mt: StandardMaterial3D = mi.get_active_material(k) as StandardMaterial3D
			if mt != null:
				mt.no_depth_test = true
				mt.render_priority = 10
	for c in n.get_children():
		_no_clip(c)

func _find_mesh_instance(n: Node) -> MeshInstance3D:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null:
		return mi
	for c in n.get_children():
		var r: MeshInstance3D = _find_mesh_instance(c)
		if r != null:
			return r
	return null

func _load_nail_mesh() -> ArrayMesh:
	return _make_nail_mesh()

func _find_skeleton(n: Node) -> Skeleton3D:
	var sk := n as Skeleton3D
	if sk != null:
		return sk
	for c in n.get_children():
		var r: Skeleton3D = _find_skeleton(c)
		if r != null:
			return r
	return null

func _build_assistant_model(body: Node3D, m_extra: Dictionary) -> void:
	assistant_mats = []
	var names: Array = ["Spine", "Head", "UpperArmR", "LowerArmR", "HandR", "UpperArmL", "LowerArmL", "UpperLegL", "UpperLegR", "LowerLegL", "LowerLegR"]
	if ResourceLoader.exists(ASSISTANT_PATH):
		var res: Resource = load(ASSISTANT_PATH)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			body.add_child(inst)
			var mi: MeshInstance3D = _find_mesh_instance(inst)
			if mi != null:
				for k in mi.get_surface_override_material_count():
					var mt: Material = mi.get_active_material(k)
					if mt != null:
						assistant_mats.append(mt)
			var sk: Skeleton3D = _find_skeleton(inst)
			if sk != null:
				var bones: Dictionary = {}
				var pose: Dictionary = {}
				for bn in names:
					var bi: int = sk.find_bone(str(bn))
					if bi >= 0:
						bones[bn] = bi
						pose[bn] = 0.0
				m_extra["skel"] = sk
				m_extra["bones"] = bones
				m_extra["pose"] = pose
				m_extra["body_mi"] = mi
				_attach_shirt(body, mi, m_extra)
				# martillo pegado a la mano derecha (sigue al hueso)
				var hand: int = sk.find_bone("HandR")
				if hand >= 0:
					var ba := BoneAttachment3D.new()
					sk.add_child(ba)
					ba.bone_name = "HandR"
					var claw: Node3D = _attach_claw_model(ba, 3.0, 1)
					if claw == null:
						_add_box(ba, Vector3(0.05, 0.05, 1.0), Vector3(0.0, -0.03, 0.5), _mat(Color(0.5, 0.31, 0.14), 0.8))
						_add_box(ba, Vector3(0.18, 0.18, 0.36), Vector3(0.0, -0.03, 1.02), _mat(Color(0.62, 0.62, 0.68), 0.4, 0.8))
				return
	# sin modelo: figura simple
	_add_cyl(body, 0.2, 1.4, Vector3(0.0, 0.7, 0.0), _mat(Color(0.9, 0.5, 0.7), 0.8))
	_add_sphere(body, 0.2, Vector3(0.0, 1.55, 0.0), _mat(Color(1.0, 0.85, 0.75), 0.8))

# mode: 0 = corre, 1 = golpea (ph = avance del golpe 0..1), 2 = espera
func _attach_shirt(body: Node3D, body_mi: MeshInstance3D, m_extra: Dictionary) -> void:
	m_extra["shirt_sk"] = null
	m_extra["shirt_bones"] = {}
	if not ResourceLoader.exists(SHIRT_PATH):
		return
	var res: Resource = load(SHIRT_PATH)
	if not (res is PackedScene):
		return
	var inst: Node = (res as PackedScene).instantiate()
	body.add_child(inst)
	var shirt_sk: Skeleton3D = _find_skeleton(inst)
	if shirt_sk == null:
		return
	var names: Array = ["Spine", "Chest", "Neck", "UpperArmR", "LowerArmR", "UpperArmL", "LowerArmL"]
	var bones: Dictionary = {}
	for bn in names:
		var bi: int = shirt_sk.find_bone(str(bn))
		if bi >= 0:
			bones[bn] = bi
	m_extra["shirt_sk"] = shirt_sk
	m_extra["shirt_bones"] = bones
	m_extra["shirt_on"] = int(data["assistant"]) >= SHIRT_UNLOCK_LEVEL
	_set_shirt_visible(m_extra, m_extra["shirt_on"])

func _set_shirt_visible(m: Dictionary, on: bool) -> void:
	m["shirt_on"] = on
	var shirt_sk: Skeleton3D = m.get("shirt_sk")
	if shirt_sk != null:
		shirt_sk.visible = on
	var body_mi: MeshInstance3D = m.get("body_mi")
	if body_mi != null:
		if on:
			var tmat := StandardMaterial3D.new()
			tmat.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
			tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			tmat.no_depth_test = false
			body_mi.set_surface_override_material(AIKO_SWEATER_SURFACE, tmat)
		else:
			body_mi.set_surface_override_material(AIKO_SWEATER_SURFACE, null)

func _assistant_anim(m: Dictionary, delta: float, mode: int, ph: float, speed: float) -> void:
	var sk: Skeleton3D = m["skel"]
	if sk == null:
		return
	var arm: Node3D = m["arm"]
	var cur: Dictionary = m["pose"]
	var bones: Dictionary = m["bones"]
	var tgt: Dictionary = {}
	for bn in cur.keys():
		tgt[bn] = 0.0
	# brazo derecho: martillo listo
	tgt["UpperArmR"] = -0.7
	tgt["LowerArmR"] = -0.5
	tgt["HandR"] = -0.3
	var bob: float = 0.0
	var rate: float = 16.0
	if mode == 0:
		m["phase"] = float(m["phase"]) + speed * delta * 2.4
		var sn: float = sin(float(m["phase"]))
		tgt["UpperLegL"] = -sn * 0.7
		tgt["UpperLegR"] = sn * 0.7
		tgt["LowerLegL"] = maxf(0.0, sn) * 0.9
		tgt["LowerLegR"] = maxf(0.0, -sn) * 0.9
		tgt["UpperArmL"] = sn * 0.6
		tgt["LowerArmL"] = -0.3
		tgt["Spine"] = 0.12
		bob = absf(sn) * 0.05
	elif mode == 1:
		rate = 40.0
		var ua: float = -0.7
		var la: float = -0.5
		var ha: float = -0.3
		if ph < 0.55:
			var k: float = smoothstep(0.0, 1.0, ph / 0.55)
			ua = lerpf(-0.7, -1.9, k)
			ha = -0.3
		else:
			var k2: float = pow((ph - 0.55) / 0.45, 2.0)
			ua = lerpf(-1.9, -0.5, k2)
			la = lerpf(-0.5, -0.3, k2)
			ha = lerpf(-0.3, 1.6, k2)
		tgt["UpperArmR"] = ua
		tgt["LowerArmR"] = la
		tgt["HandR"] = ha
		var lean: float = 0.1
		if ph > 0.55:
			lean = 0.1 + 0.3 * ((ph - 0.55) / 0.45)
		tgt["Spine"] = lean
		tgt["UpperLegL"] = -0.25
		tgt["UpperLegR"] = 0.2
		tgt["LowerLegR"] = 0.2
		tgt["UpperArmL"] = -0.2
	elif mode == 3:
		rate = 5.0
		tgt["UpperLegL"] = -1.3
		tgt["UpperLegR"] = -1.3
		tgt["LowerLegL"] = 1.3
		tgt["LowerLegR"] = 1.3
		tgt["Spine"] = 0.15
		tgt["UpperArmL"] = 0.25
		tgt["UpperArmR"] = 0.25
		tgt["LowerArmL"] = -0.25
		tgt["LowerArmR"] = -0.25
		tgt["Head"] = 0.55 + sin(t_global * 1.1) * 0.04
	else:
		tgt["Spine"] = sin(t_global * 2.0) * 0.02
		tgt["UpperArmL"] = sin(t_global * 2.0) * 0.05
	var shirt_sk: Skeleton3D = m.get("shirt_sk")
	var shirt_bones: Dictionary = m.get("shirt_bones", {})
	for bn in tgt.keys():
		if not bones.has(bn):
			continue
		var a: float = lerpf(float(cur[bn]), float(tgt[bn]), clampf(delta * rate, 0.0, 1.0))
		cur[bn] = a
		var q := Quaternion(Vector3.RIGHT, a)
		sk.set_bone_pose_rotation(int(bones[bn]), q)
		if shirt_sk != null and bool(m.get("shirt_on", false)) and shirt_bones.has(bn):
			shirt_sk.set_bone_pose_rotation(int(shirt_bones[bn]), q)
	arm.position.y = bob

func _update_aiko(m: Dictionary, node: Node3D, arm: Node3D, delta: float) -> void:
	var alv: int = maxi(1, int(data["assistant"]))
	var amul: float = 1.0 + 0.15 * float(alv - 1)
	var move_speed: float = 3.4 * amul
	var period: float = 1.0 / amul
	var hit_r: float = 1.2 + 0.3 * float(alv - 1)
	var is_night: bool = float(sky_ctl.night) > NIGHT_SLEEP_THRESHOLD
	if is_night != bool(m.get("sleeping", false)):
		m["sleeping"] = is_night
		m["has"] = false
		m["t"] = 0.0
		m["sphase"] = 1 if is_night else 8
	if bool(m["sleeping"]):
		_aiko_sleep_routine(m, node, delta, move_speed)
		return
	if int(m.get("sphase", 0)) >= 8:
		_aiko_wake_routine(m, node, delta, move_speed)
		return
	node.position.y = _ground_height(node.position.x, node.position.z)
	if not bool(m["has"]):
		m["retarget"] = float(m["retarget"]) - delta
		if float(m["retarget"]) <= 0.0:
			m["retarget"] = 0.5
			var idx: int = _pick_target(node.position)
			if idx >= 0:
				m["target"] = Vector3(npos[idx].x, 0.0, npos[idx].y)
				m["has"] = true
		_assistant_anim(m, delta, 2, 0.0, 0.0)
		return
	var tgt: Vector3 = m["target"]
	var to: Vector3 = tgt - node.position
	to.y = 0.0
	var dist: float = to.length()
	if dist > 1.1:
		var step: float = minf(dist, move_speed * delta)
		var prev_pos: Vector3 = node.position
		node.position += to / dist * step
		if _house_blocked(node.position.x, node.position.z):
			node.position = prev_pos
			m["has"] = false
		node.rotation.y = atan2(to.x, to.z)
		_assistant_anim(m, delta, 0, 0.0, move_speed)
	else:
		m["t"] = float(m["t"]) + delta
		var ph: float = clampf(float(m["t"]) / period, 0.0, 1.0)
		_assistant_anim(m, delta, 1, ph, 0.0)
		if float(m["t"]) >= period:
			m["t"] = 0.0
			m["has"] = false
			var res: Dictionary = _sink_area(tgt, hit_r, 1)
			if int(res["n"]) > 0 and tick_cooldown <= 0.0:
				tick_cooldown = 0.2
				_play("weak", -14.0, randf_range(1.0, 1.3))

# Mueve node en linea recta hacia target. Devuelve true al llegar.
# Se usa solo en tramos que ya sabemos libres de paredes (confirmados a mano).
func _aiko_walk_to(node: Node3D, target: Vector3, move_speed: float, delta: float) -> bool:
	var to: Vector3 = target - node.position
	to.y = 0.0
	var d: float = to.length()
	if d < 0.35:
		return true
	var step: float = minf(d, move_speed * delta)
	node.position += to / d * step
	node.rotation.y = atan2(to.x, to.z)
	node.position.y = _ground_height(node.position.x, node.position.z)
	return false

# Camino de ida hacia el banco: primero sale a un anillo que rodea toda la
# casa sin tocarla, gira por ese anillo hasta quedar alineado con la
# escalera del porche, y recien ahi entra en linea recta (ese tramo ya esta
# comprobado que no cruza ninguna pared).
func _aiko_sleep_routine(m: Dictionary, node: Node3D, delta: float, move_speed: float) -> void:
	var phase: int = int(m.get("sphase", 1))
	var south_angle: float = atan2(AIKO_WP1.x, AIKO_WP1.z)
	match phase:
		1:
			var ang: float = atan2(node.position.x, node.position.z)
			var circle_pt := Vector3(sin(ang) * AIKO_SAFE_R, 0.0, cos(ang) * AIKO_SAFE_R)
			if _aiko_walk_to(node, circle_pt, move_speed, delta):
				m["sphase"] = 2
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		2:
			var cur_ang: float = atan2(node.position.x, node.position.z)
			var diff: float = wrapf(south_angle - cur_ang, -PI, PI)
			var max_step: float = move_speed * delta / AIKO_SAFE_R
			var step_ang: float = clampf(diff, -max_step, max_step)
			var new_ang: float = cur_ang + step_ang
			node.position = Vector3(sin(new_ang) * AIKO_SAFE_R, 0.0, cos(new_ang) * AIKO_SAFE_R)
			node.position.y = _ground_height(node.position.x, node.position.z)
			node.rotation.y = atan2(AIKO_WP1.x - node.position.x, AIKO_WP1.z - node.position.z)
			_assistant_anim(m, delta, 0, 0.0, move_speed)
			if absf(diff) < 0.03:
				m["sphase"] = 3
		3:
			if _aiko_walk_to(node, AIKO_WP1, move_speed, delta):
				m["sphase"] = 4
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		4:
			if _aiko_walk_to(node, AIKO_WP2, move_speed, delta):
				m["sphase"] = 5
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		5:
			if _aiko_walk_to(node, AIKO_WP3, move_speed, delta):
				m["sphase"] = 6
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		6:
			if _aiko_walk_to(node, AIKO_BENCH_APPROACH, move_speed, delta):
				m["sphase"] = 7
			else:
				_assistant_anim(m, delta, 0, 0.0, move_speed)
		_:
			node.position.x = AIKO_BENCH_POS.x
			node.position.z = AIKO_BENCH_POS.z
			node.position.y = AIKO_SEAT_Y - AIKO_HIP_H
			node.rotation.y = PI
			_assistant_anim(m, delta, 3, 0.0, 0.0)

# Camino de vuelta: deshace los mismos tramos conocidos (banco -> puerta ->
# escalera -> campo abierto) y recien ahi vuelve al comportamiento de dia,
# que ya elige objetivos cercanos y no necesita rodear la casa.
func _aiko_wake_routine(m: Dictionary, node: Node3D, delta: float, move_speed: float) -> void:
	var phase: int = int(m.get("sphase", 8))
	match phase:
		8:
			if _aiko_walk_to(node, AIKO_BENCH_APPROACH, move_speed, delta):
				m["sphase"] = 85
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		85:
			if _aiko_walk_to(node, AIKO_WP3, move_speed, delta):
				m["sphase"] = 9
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		9:
			if _aiko_walk_to(node, AIKO_WP2, move_speed, delta):
				m["sphase"] = 10
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		10:
			if _aiko_walk_to(node, AIKO_WP1, move_speed, delta):
				m["sphase"] = 0
				m["has"] = false
			_assistant_anim(m, delta, 0, 0.0, move_speed)
		_:
			m["sphase"] = 0

func _drone_fire(m: Dictionary, node: Node3D, tgt: Vector3, r: float) -> void:
	m["side"] = 1 - int(m["side"])
	var sx: float = 0.27
	if int(m["side"]) == 1:
		sx = -0.27
	var from: Vector3 = node.to_global(Vector3(sx, 0.05, 0.55))
	if shot_mat == null:
		shot_mat = _mat(Color(1.0, 0.6, 0.2))
		shot_mat.emission_enabled = true
		shot_mat.emission = Color(1.0, 0.55, 0.1)
		shot_mat.emission_energy_multiplier = 4.0
	var shot := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.05, 0.35)
	shot.mesh = bm
	shot.material_override = shot_mat
	shot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shot)
	shot.global_position = from
	shot.look_at(tgt, Vector3.UP)
	shots.append({"node": shot, "target": tgt, "r": r})
	# destello en la boca del cañón
	var fl := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	fl.mesh = sm
	fl.material_override = shot_mat
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fl)
	fl.global_position = from
	var tw := fl.create_tween()
	tw.tween_property(fl, "scale", Vector3.ZERO, 0.12)
	tw.tween_callback(fl.queue_free)
	if tick_cooldown <= 0.0:
		tick_cooldown = 0.08
		_play("weak", -8.0, 1.9)

func _update_shots(delta: float) -> void:
	var k: int = 0
	while k < shots.size():
		var sh: Dictionary = shots[k]
		var nd: Node3D = sh["node"]
		var tgt: Vector3 = sh["target"]
		var to: Vector3 = tgt - nd.global_position
		var d: float = to.length()
		var step: float = 32.0 * delta
		if d <= step:
			var res: Dictionary = _sink_area(tgt, float(sh["r"]), 1)
			dust.global_position = tgt + Vector3(0.0, 0.1, 0.0)
			(dust.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.5
			dust.restart()
			dust.emitting = true
			if int(res["n"]) > 0 and tick_cooldown <= 0.0:
				tick_cooldown = 0.08
				_play("hit", -10.0, randf_range(1.0, 1.3))
			nd.queue_free()
			shots.remove_at(k)
		else:
			nd.global_position += to / d * step
			k += 1

func _drone_cost(n: int) -> int:
	return int(9000.0 * pow(2.0, float(n)))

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
		var kind: int = int(m["kind"])
		if kind == 2:
			_update_aiko(m, node, arm, delta)
			continue
		var move_speed: float = 2.2 * spd
		var period: float = 0.9 / spd
		var hit_r: float = _machine_radius()
		var stop_d: float = 0.5
		if kind == 1:
			move_speed = 4.5 * spd
			period = 1.3 / spd
			hit_r = 1.0 + 0.1 * float(int(data["motor"]))
			stop_d = 5.5
			node.position.y = 2.6 + sin(t_global * 3.0 + node.position.x) * 0.08
			for r in m["rotors"]:
				var rn: Node3D = r
				rn.rotation.y += 45.0 * delta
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
		if dist > stop_d:
			var step: float = minf(dist, move_speed * delta)
			var prev_pos: Vector3 = node.position
			node.position += to / dist * step
			if kind != 1 and _house_blocked(node.position.x, node.position.z):
				node.position = prev_pos
				m["has"] = false
			node.rotation.y = atan2(to.x, to.z)
			arm.rotation = Vector3.ZERO
			if kind == 1:
				arm.position.y = 0.0
				arm.rotation.x = 0.12
			else:
				arm.position.y = absf(sin(t_global * 14.0)) * 0.012
				var wspin: float = ROLLER_SPIN_SIGN * (move_speed / (ROLLER_DRUM_R * ROLLER_SCALE)) * delta
				for d in m["drums"]:
					var dn: Node3D = d
					dn.rotation.z += wspin
		else:
			m["t"] = float(m["t"]) + delta
			if kind == 1:
				node.rotation.y = atan2(to.x, to.z)
				arm.position.y = -absf(sin(float(m["t"]) / period * PI)) * 0.3
			else:
				arm.rotation.z = sin(t_global * 40.0) * 0.025
				arm.position.y = absf(sin(t_global * 30.0)) * 0.02
				for d2 in m["drums"]:
					var dn2: Node3D = d2
					dn2.rotation.z += ROLLER_SPIN_SIGN * 2.5 * delta
			if float(m["t"]) >= period:
				m["t"] = 0.0
				m["has"] = false
				if kind == 1:
					_drone_fire(m, node, tgt, hit_r)
				else:
					var res: Dictionary = _sink_area(tgt, hit_r, 1)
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
		var sens: float = float(SENS_VALUES[int(data["sens"])])
		yaw -= deg_to_rad(rel.x * sens)
		pitch = clampf(pitch - deg_to_rad(rel.y * sens), deg_to_rad(-80.0), deg_to_rad(50.0))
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

	sky_ctl.update(delta, golden_t > 0.0)
	data["time_of_day"] = sky_ctl.tod
	_update_day_effects(delta)
	_update_ambience(delta)

	if state == State.PLAYING:
		data["play_time"] = float(data["play_time"]) + delta
		_move_player(delta)
		var hold: bool = hit_id != -1 or Input.is_physical_key_pressed(KEY_SPACE)
		if bool(data["auto_hit"]):
			aim_timer -= delta
			if aim_timer <= 0.0:
				aim_timer = 0.12
				aim_has_nails = _aim_has_nails()
			if aim_has_nails:
				hold = true
		if hold and not swinging:
			_try_swing()
		_update_magnet(delta)
		_update_events(delta)
		if combo > 0:
			combo_timer -= delta
			if combo_timer <= 0.0:
				combo = 0
	_auto_quality(delta)
	_update_sinks(delta)
	_update_shots(delta)
	_update_grass_pending()
	_update_mask(delta)
	_update_diag(delta)
	_update_machines(delta)
	_update_ring()
	if not swinging:
		hammer.position = REST_POS + Vector3(sin(t_global * 1.2) * 0.005, sin(t_global * 1.6) * 0.01 + absf(sin(t_global * 9.0)) * 0.025 * walk_amount, 0.0)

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
		mrate_s = lerpf(mrate_s, machine_acc / rate_timer, 0.1)
		income_acc = 0.0
		machine_acc = 0.0
		rate_timer = 0.0
	status_timer += delta
	if status_timer >= 0.2:
		status_timer = 0.0
		_check_achievements()
		_check_hints()
		_update_objective()
		_refresh_status()
	mm_dyn_timer += delta
	if mm_dyn_timer >= 0.3:
		mm_dyn_timer = 0.0
		_update_minimap_dynamic()
	mm_cells_timer -= delta
	if mm_cells_timer <= 0.0:
		mm_cells_timer = 1.5
		_update_minimap_cells()
	save_timer += delta
	if save_timer >= 25.0:
		save_timer = 0.0
		_save()

func _update_day_effects(delta: float) -> void:
	var night: float = float(sky_ctl.night)
	var rain: float = float(sky_ctl.rain)
	glass_mat.emission_energy_multiplier = 0.4 + 2.2 * night
	porch_light.light_energy = 1.8 * night
	spot.light_energy = 2.5 * night
	for l in deco_lights:
		var ol: OmniLight3D = l
		ol.light_energy = 0.3 + 1.4 * night
	var cc: Color = Color(1.0, 1.0, 1.0).lerp(Color(0.12, 0.14, 0.22), night)
	cc = cc.lerp(Color(0.5, 0.52, 0.56) * (1.0 - 0.8 * night), rain * 0.7)
	cloud_mat.albedo_color = cc
	if assistant_mats.size() > 0:
		var k: float = lerpf(0.4, 1.0, float(sky_ctl.day))
		for am in assistant_mats:
			var sm3: StandardMaterial3D = am as StandardMaterial3D
			if sm3 != null:
				sm3.albedo_color = Color(k, k, k)
	clouds_root.rotation.y += delta * 0.01
	rain_fx.emitting = rain > 0.05

func _update_events(delta: float) -> void:
	event_timer -= delta
	if event_timer <= 0.0:
		event_timer = randf_range(240.0, 480.0)
		if golden_t <= 0.0:
			golden_t = 30.0
			hud.flash_text("¡Hora dorada! Créditos x2 por 30 s", Color(1.0, 0.85, 0.3), 46)
			_play("milestone", -4.0, 1.1)
	if golden_t > 0.0:
		golden_t = maxf(0.0, golden_t - delta)

func _update_magnet(delta: float) -> void:
	var mr: float = float(MAGNET_R[int(data["magnet"])])
	if mr <= 0.0:
		return
	magnet_timer += delta
	if magnet_timer >= 0.3:
		magnet_timer = 0.0
		var res: Dictionary = _sink_area(Vector3(player.position.x, 0.0, player.position.z), mr, 2)
		if int(res["n"]) > 0 and tick_cooldown <= 0.0:
			tick_cooldown = 0.2
			_play("weak", -16.0, 1.4)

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
	walk_amount = move.length()
	var fwd: Vector3 = -player.global_transform.basis.z
	var right: Vector3 = player.global_transform.basis.x
	var dir: Vector3 = right * move.x + fwd * (-move.y)
	var old: Vector3 = player.position
	var np_x: float = old.x + dir.x * WALK_SPEED * delta
	var np_z: float = old.z + dir.z * WALK_SPEED * delta
	if _house_blocked(np_x, old.z):
		np_x = old.x
	if _house_blocked(np_x, np_z):
		np_z = old.z
	var flat := Vector2(np_x, np_z)
	var maxr: float = field_radius + 6.0
	if flat.length() > maxr:
		flat = flat.normalized() * maxr
	player.position.x = flat.x
	player.position.z = flat.y
	player.position.y = lerpf(player.position.y, _ground_height(flat.x, flat.y), clampf(delta * 12.0, 0.0, 1.0))
	if walk_amount > 0.1:
		step_timer += delta * walk_amount
		if step_timer >= 0.5:
			step_timer = 0.0
			_play("step", -14.0, randf_range(0.85, 1.2))
	cam.position.y = EYE_H + sin(t_global * 9.0) * 0.03 * walk_amount

func _load_house_grid() -> void:
	var raw: PackedByteArray = Marshalls.base64_to_raw(HouseCol.DATA)
	var total: int = HouseCol.W * HouseCol.H
	house_grid = PackedByteArray()
	house_grid.resize(total)
	for i in total:
		house_grid[i] = (int(raw[i >> 3]) >> (7 - (i & 7))) & 1

# true si el punto (x, z) del mundo esta dentro de la casa (pared, baranda, banco...)
func _house_blocked(wx: float, wz: float) -> bool:
	if house_grid.size() == 0:
		return false
	var gx: int = floori((wx / HOUSE_SCALE - HouseCol.X0) / HouseCol.CELL)
	var gz: int = floori((wz / HOUSE_SCALE - HouseCol.Z0) / HouseCol.CELL)
	if gx < 0 or gx >= HouseCol.W or gz < 0 or gz >= HouseCol.H:
		return false
	return house_grid[gz * HouseCol.W + gx] == 1

# altura del piso: el porche esta 0,5 m arriba, con una rampa corta en el borde
func _ground_height(wx: float, wz: float) -> float:
	var mx: float = wx / HOUSE_SCALE
	var mz: float = wz / HOUSE_SCALE
	var dx: float = maxf(maxf(HouseCol.DECK_X0 - mx, mx - HouseCol.DECK_X1), 0.0)
	var dz: float = maxf(maxf(HouseCol.DECK_Z0 - mz, mz - HouseCol.DECK_Z1), 0.0)
	var d: float = maxf(dx, dz)
	return HouseCol.DECK_H * HOUSE_SCALE * (1.0 - clampf(d / 0.35, 0.0, 1.0))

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
	var res: Dictionary = _sink_area(p, r, 0)
	var n: int = int(res["n"])
	_hit_colossus(p)

	dust.global_position = p + Vector3(0.0, 0.1, 0.0)
	(dust.process_material as ParticleProcessMaterial).emission_sphere_radius = maxf(0.2, r * 0.8)
	dust.restart()
	dust.emitting = true
	if n > 0:
		combo += 1
		combo_timer = 2.0
		if hint_on:
			hint_on = false
			hud.set_hint("")
		if combo > int(data["best_combo"]):
			data["best_combo"] = combo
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
	var ft := create_tween()
	ft.tween_property(cam, "fov", BASE_FOV - 3.0, 0.04)
	ft.tween_property(cam, "fov", BASE_FOV, 0.1)

# ---------------------------------------------------------------- logros y ayudas

func _ach_done(i: int) -> bool:
	var cleared: int = int(data["total_cleared"])
	var mask: int = int(data["found_mask"])
	match i:
		0:
			return cleared >= 100
		1:
			return cleared >= 1000
		2:
			return cleared >= 10000
		3:
			return cleared >= 100000
		4:
			return (mask & 30) != 0
		5:
			return mask == 31
		6:
			return int(data["machines"]) >= 5
		7:
			return int(data["machines"]) >= 20
		8:
			return int(data["tool"]) >= TOOL_RADIUS.size() - 1
		9:
			return int(data["fields_cleared"]) >= 1
		10:
			return int(data["colossus_kills"]) >= 1
		11:
			return int(data["best_combo"]) >= 50
		12:
			return int(data["stars"]) >= 1
	return false

func _check_achievements() -> void:
	var mask: int = int(data["ach_mask"])
	for i in ACH_NAMES.size():
		if (mask & (1 << i)) == 0 and _ach_done(i):
			mask = mask | (1 << i)
			data["ach_mask"] = mask
			var reward: int = int(ACH_REWARD[i])
			data["credits"] = int(data["credits"]) + reward
			hud.flash_text("Logro: %s (+%s)" % [str(ACH_NAMES[i]), _fmt(float(reward))], Color(0.6, 1.0, 0.8), 42)
			_play("milestone", -4.0, 1.2)
			_save()

func _check_hints() -> void:
	if state != State.PLAYING:
		return
	var hints: int = int(data["hints"])
	if (hints & 4) == 0 and colossus_node != null and int(data["obj"]) >= 3:
		data["hints"] = hints | 4
		hud.flash_text("Hay un Clavo Colosal: buscá el rayo violeta", Color(0.85, 0.5, 1.0), 40)

func _obj_frac(i: int) -> float:
	var cleared: int = int(data["total_cleared"])
	match i:
		0:
			return clampf(float(cleared) / 10.0, 0.0, 1.0)
		1:
			return 1.0 if int(data["tool"]) >= 1 else 0.0
		2:
			return clampf(float(cleared) / 100.0, 0.0, 1.0)
		3:
			return 1.0 if int(data["machines"]) + int(data["drones"]) >= 1 else 0.0
		4:
			return 1.0 if (int(data["found_mask"]) & 30) != 0 else 0.0
		5:
			var pct: float = 100.0 * (1.0 - float(alive_count) / maxf(1.0, float(field_n)))
			return clampf(pct / 50.0, 0.0, 1.0)
		6:
			return 1.0 if int(data["colossus_kills"]) >= 1 else 0.0
		7:
			return 1.0 if int(data["magnet"]) >= 1 else 0.0
		8:
			return 1.0 if int(data["fields_cleared"]) >= 1 else 0.0
		9:
			return 1.0 if int(data["stars"]) >= 1 else 0.0
	return 0.0

func _update_objective() -> void:
	var step: int = int(data["obj"])
	if step >= OBJ_TEXT.size():
		hud.set_objective("", 0.0)
		return
	var frac: float = _obj_frac(step)
	hud.set_objective("Objetivo: %s" % str(OBJ_TEXT[step]), frac)
	if frac >= 1.0:
		var reward: int = int(OBJ_REWARD[step])
		data["obj"] = step + 1
		if reward > 0:
			data["credits"] = int(data["credits"]) + reward
		hud.flash_text("¡Objetivo cumplido! +%s créditos" % _fmt(float(reward)), Color(0.6, 1.0, 0.8), 44)
		_play("milestone", -4.0, 1.1)
		_save()

# ---------------------------------------------------------------- tienda

func _seed_cost(level: int) -> int:
	return int(float(SEED_BASE_COST) * pow(SEED_GROWTH, float(level)))

func _machine_cost(n: int) -> int:
	return int(220.0 * pow(1.75, float(n)))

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

func _fmt_time(secs: float) -> String:
	var s: int = int(secs)
	return "%dh %02dm" % [int(float(s) / 3600.0), int(float(s % 3600) / 60.0)]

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
		items.append({"id": "machine", "text": "Comprar aplanadora #%d - %s créditos" % [nm + 1, _fmt(float(c3))], "enabled": credits >= c3})
	else:
		items.append({"id": "none", "text": "Aplanadoras al máximo (%d)" % MAX_MACHINES, "enabled": false})
	var ndr: int = int(data["drones"])
	if ndr < MAX_DRONES:
		var cdr: int = _drone_cost(ndr)
		items.append({"id": "drone", "text": "Comprar dron martillador #%d - %s créditos" % [ndr + 1, _fmt(float(cdr))], "enabled": credits >= cdr})
	else:
		items.append({"id": "none", "text": "Drones al máximo (%d)" % MAX_DRONES, "enabled": false})
	var alvl: int = int(data["assistant"])
	if alvl == 0:
		var ca0: int = int(ASSISTANT_COST[0])
		items.append({"id": "assistant", "text": "Contratar a Aiko, tu asistente - %s créditos" % _fmt(float(ca0)), "enabled": credits >= ca0})
	elif alvl < ASSISTANT_COST.size():
		var ca1: int = int(ASSISTANT_COST[alvl])
		items.append({"id": "assistant", "text": "Mejorar a Aiko a Nv%d - %s créditos" % [alvl + 1, _fmt(float(ca1))], "enabled": credits >= ca1})
	else:
		items.append({"id": "none", "text": "Aiko al máximo", "enabled": false})
	var motor: int = int(data["motor"])
	if motor < MOTOR_COST.size():
		var c4: int = int(MOTOR_COST[motor])
		items.append({"id": "motor", "text": "Motores de aplanadoras Nv%d - %s créditos" % [motor + 1, _fmt(float(c4))], "enabled": credits >= c4})
	else:
		items.append({"id": "none", "text": "Motores al máximo", "enabled": false})
	var mag: int = int(data["magnet"])
	if mag < MAGNET_COST.size():
		var c5: int = int(MAGNET_COST[mag])
		items.append({"id": "magnet", "text": "Imán de clavos Nv%d (radio %.1f m) - %s créditos" % [mag + 1, float(MAGNET_R[mag + 1]), _fmt(float(c5))], "enabled": credits >= c5})
	else:
		items.append({"id": "none", "text": "Imán al máximo", "enabled": false})
	var seeds_now: int = int(data["seeds"])
	if seeds_now < 1:
		var sc: int = _seed_cost(int(data["field_level"]))
		items.append({"id": "seed", "text": "Semilla para el lote %d - %s créditos" % [int(data["field_level"]) + 1, _fmt(float(sc))], "enabled": credits >= sc})
	else:
		items.append({"id": "none", "text": "Ya tenés una semilla lista: andá a sembrarla", "enabled": false})

	var need: int = 2 + int(data["stars"])
	var lvl: int = int(data["field_level"])
	var rtext: String = "Renacer: +25%% créditos para siempre (plantaste %d lotes, llevás %d)" % [need, lvl]
	if rebirth_confirm:
		rtext = "¿SEGURO? Reinicia créditos, herramientas y máquinas. Tocá de nuevo para renacer"
	items.append({"id": "rebirth", "text": rtext, "enabled": lvl >= need})
	return items

func _shop_info() -> String:
	var mask: int = int(data["found_mask"])
	var stars: int = int(data["stars"])
	var s: String = "Créditos: %s   Estrellas: %d (+%d%%)\nHerramienta: %s   Aplanadoras: %d   Drones: %d   Imán: Nv%d\n" % [_fmt(float(int(data["credits"]))), stars, stars * 25, str(TOOL_NAMES[int(data["tool"])]), int(data["machines"]), int(data["drones"]), int(data["magnet"])]
	var al: int = int(data["assistant"])
	if al > 0:
		s += "Aiko (asistente): Nv%d\n" % al
	else:
		s += "Aiko (asistente): sin contratar\n"
	s += "Clavos clavados: %d   Lotes plantados: %d   Combo máx: %d   Colosales: %d\nTiempo jugado: %s\n\n" % [int(data["total_cleared"]), int(data["fields_cleared"]), int(data["best_combo"]), int(data["colossus_kills"]), _fmt_time(float(data["play_time"]))]
	s += "Vitrina de clavos (cada raro suma +10%%):\n"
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
	s += "\n\nLogros:\n"
	var amask: int = int(data["ach_mask"])
	for i in ACH_NAMES.size():
		var m3: String = "[ ]"
		if (amask & (1 << i)) != 0:
			m3 = "[x]"
		s += "%s %s\n" % [m3, str(ACH_NAMES[i])]
	return s

func _on_shop_open() -> void:
	if state != State.PLAYING:
		return
	state = State.SHOP
	rebirth_confirm = false
	_reset_touch()
	hud.open_shop(_shop_items(), _shop_info())

func _on_shop_close() -> void:
	hud.close_shop()
	state = State.PLAYING
	_save()

func _on_settings_open() -> void:
	if state != State.PLAYING:
		return
	state = State.SHOP
	_reset_touch()
	hud.open_settings()

func _on_settings_close() -> void:
	hud.close_settings()
	state = State.PLAYING
	_save()

func _on_shop_buy(id: String) -> void:
	var credits: int = int(data["credits"])
	var bought: bool = false
	if id != "rebirth":
		rebirth_confirm = false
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
		"assistant":
			var al2: int = int(data["assistant"])
			if al2 < ASSISTANT_COST.size():
				var cas: int = int(ASSISTANT_COST[al2])
				if credits >= cas:
					data["credits"] = credits - cas
					data["assistant"] = al2 + 1
					if al2 == 0:
						_spawn_machine(2)
						hud.flash_text("¡Aiko se unió al equipo!", Color(1.0, 0.7, 0.9), 46)
					else:
						hud.flash_text("¡Aiko subió a Nv%d!" % (al2 + 1), Color(1.0, 0.7, 0.9), 46)
					if al2 + 1 == SHIRT_UNLOCK_LEVEL:
						for mo in machines:
							if int(mo["kind"]) == 2:
								_set_shirt_visible(mo, true)
						hud.flash_text("¡Aiko tiene remera nueva!", Color(0.8, 0.9, 1.0), 40)
					bought = true
		"drone":
			var nd2: int = int(data["drones"])
			if nd2 < MAX_DRONES:
				var cd: int = _drone_cost(nd2)
				if credits >= cd:
					data["credits"] = credits - cd
					data["drones"] = nd2 + 1
					_spawn_machine(1)
					bought = true
		"motor":
			var lvl3: int = int(data["motor"])
			if lvl3 < MOTOR_COST.size():
				var c4: int = int(MOTOR_COST[lvl3])
				if credits >= c4:
					data["credits"] = credits - c4
					data["motor"] = lvl3 + 1
					bought = true
		"magnet":
			var lvl4: int = int(data["magnet"])
			if lvl4 < MAGNET_COST.size():
				var c5: int = int(MAGNET_COST[lvl4])
				if credits >= c5:
					data["credits"] = credits - c5
					data["magnet"] = lvl4 + 1
					bought = true
		"seed":
			if int(data["seeds"]) < 1:
				var sc2: int = _seed_cost(int(data["field_level"]))
				if credits >= sc2:
					data["credits"] = credits - sc2
					data["seeds"] = int(data["seeds"]) + 1
					bought = true
		"rebirth":
			var need: int = 2 + int(data["stars"])
			if int(data["field_level"]) >= need:
				if rebirth_confirm:
					_rebirth()
					bought = true
				else:
					rebirth_confirm = true
					hud.refresh_shop(_shop_items(), _shop_info())
					return
	if bought:
		_play("buy", 0.0, 1.0)
		_save()
		hud.refresh_shop(_shop_items(), _shop_info())
		_refresh_status()

func _rebirth() -> void:
	rebirth_confirm = false
	for sh in shots:
		var snd: Node3D = sh["node"]
		snd.queue_free()
	shots.clear()
	for m in machines:
		var nd: Node3D = m["node"]
		nd.queue_free()
	machines.clear()
	data["stars"] = int(data["stars"]) + 1
	data["seeds"] = 0
	data["sown"] = false
	data["credits"] = 0
	data["tool"] = 0
	data["arm"] = 0
	data["machines"] = 0
	data["drones"] = 0
	data["assistant"] = 0
	data["motor"] = 0
	data["magnet"] = 0
	data["field_level"] = 0
	data["field_seed"] = (randi() % 2000000000) + 1
	data["alive"] = PackedByteArray()
	data["colossus_hp"] = -2
	_apply_hammer_skin()
	_setup_field(false)
	_spawn_colossus()
	_update_minimap_cells()
	player.position = Vector3(0.0, 0.0, 7.0)
	combo = 0
	hud.flash_text("¡Renaciste! Estrellas: %d (+%d%% créditos)" % [int(data["stars"]), int(data["stars"]) * 25], Color(1.0, 0.9, 0.4), 46)
	_play("milestone", 0.0, 0.9)
	_vibrate(250)

func _on_plant_pressed() -> void:
	if state != State.PLAYING:
		return
	if _can_water():
		_do_water()
	elif _can_sow():
		_do_sow()
	_refresh_status()

func _on_toggle_sound() -> void:
	data["sound"] = not bool(data["sound"])
	_update_toggle_labels()
	_save()

func _on_toggle_vibrate() -> void:
	data["vibrate"] = not bool(data["vibrate"])
	_update_toggle_labels()
	_save()

func _on_toggle_music() -> void:
	data["music"] = not bool(data["music"])
	_update_toggle_labels()
	_save()

func _on_cycle_sens() -> void:
	data["sens"] = (int(data["sens"]) + 1) % 3
	_update_toggle_labels()
	_save()

func _on_toggle_quality() -> void:
	var m: int = int(data["gfx_mode"])
	if m > 0:
		data["gfx_mode"] = m - 1
	else:
		data["gfx_mode"] = 3
		gfx_level = 1
		auto_lowered = false
		low_count = 0
		high_count = 0
	_apply_quality()
	_update_toggle_labels()
	_save()

# ---------------------------------------------------------------- estado, minimapa y guardado

func _update_minimap_cells() -> void:
	var extent: float = field_radius + 6.0
	var cell_size: float = extent * 2.0 / float(MM_N)
	var out := PackedByteArray()
	out.resize(MM_N * MM_N)
	var denom: float = maxf(6.0, NAIL_DENSITY * 0.25 * cell_size * cell_size)
	for k in mm_counts.size():
		out[k] = clampi(int(float(mm_counts[k]) / denom * 255.0), 0, 255)
	hud.set_minimap_cells(out, MM_N, extent)

func _update_minimap_dynamic() -> void:
	var pts := PackedVector2Array()
	for m in machines:
		var nd: Node3D = m["node"]
		pts.append(Vector2(nd.position.x, nd.position.z))
	hud.set_minimap_dynamic(Vector2(player.position.x, player.position.z), yaw, pts, Vector2(colossus_pos.x, colossus_pos.z), colossus_node != null)

func _refresh_status() -> void:
	var credits_text: String = "Créditos: %s" % _fmt(float(int(data["credits"])))
	var rate_text: String = ""
	if rate >= 0.5:
		rate_text = "+%s/s" % _fmt(rate)
	var pct: float = 100.0 * (1.0 - float(alive_count) / maxf(1.0, float(field_n)))
	var field_text: String = "Lote %d: %d%%" % [int(data["field_level"]) + 1, int(pct)]
	var boost_text: String = ""
	if _boost() > 1.0:
		boost_text = "Raros +%d%%" % int(round((_boost() - 1.0) * 100.0))
	var stars: int = int(data["stars"])
	if stars > 0:
		if boost_text != "":
			boost_text += "   "
		boost_text += "Estrellas +%d%%" % (stars * 25)
	var combo_text: String = ""
	if combo >= 3:
		combo_text = "Combo x%d (+%d%%)" % [combo, mini(combo, 50) * 2]
	if _can_water():
		hud.set_plant_label("💧 REGAR")
		hud.set_plant_visible(state == State.PLAYING)
	elif _can_sow():
		hud.set_plant_label("🌱 SEMBRAR")
		hud.set_plant_visible(state == State.PLAYING)
	else:
		hud.set_plant_visible(false)
	var ev: String = str(sky_ctl.hour_text())
	if float(sky_ctl.rain) > 0.3:
		ev += "  Lluvia"
	if golden_t > 0.0:
		ev += "  HORA DORADA x2 (%ds)" % int(golden_t)
	hud.set_status(credits_text, rate_text, field_text, pct, boost_text, combo_text, ev)

func _load_alive(n: int) -> PackedByteArray:
	var z: String = str(data["alive_z"])
	if z != "":
		var raw: PackedByteArray = Marshalls.base64_to_raw(z)
		var dec: PackedByteArray = raw.decompress(n, FileAccess.COMPRESSION_DEFLATE)
		if dec.size() == n:
			return dec
		return PackedByteArray()
	var old: PackedByteArray = data["alive"]
	return old

func _save() -> void:
	data["alive"] = PackedByteArray()
	data["alive_z"] = Marshalls.raw_to_base64(alive.compress(FileAccess.COMPRESSION_DEFLATE))
	data["px"] = player.position.x
	data["pz"] = player.position.z
	data["yaw"] = yaw
	data["mrate"] = mrate_s
	data["last_time"] = int(Time.get_unix_time_from_system())
	data["mask_z"] = Marshalls.raw_to_base64(mask_img.get_data().compress(FileAccess.COMPRESSION_DEFLATE))
	SaveData.save_data(data)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if player != null and hud != null:
			_save()
