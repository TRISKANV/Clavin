extends Node3D

const TOTAL := 1000
const HITS_PER_NAIL := 5
const FACE_Z := -2.8
const NAIL_LEN := 0.5
const PROTRUDE := 0.4

var done := 0
var hits := 0
var swinging := false
var cam: Camera3D
var hammer: Node3D
var nail: Node3D
var label: Label
var rest_pos := Vector3(0.45, -0.75, -0.4)

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func _box(size: Vector3, c: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(c)
	return mi

func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.12, 0.12, 0.15)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	env.environment = e
	add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 20, 0)
	add_child(sun)

	var board := _box(Vector3(7, 5, 0.4), Color(0.55, 0.36, 0.2))
	board.position = Vector3(0, 1.8, -3.0)
	add_child(board)

	cam = Camera3D.new()
	cam.position = Vector3(0, 1.8, -1.6)
	cam.fov = 70
	add_child(cam)

	# Martillo grande en la mano
	hammer = Node3D.new()
	hammer.position = rest_pos
	hammer.rotation_degrees = Vector3(25, 0, -8)
	var handle := _box(Vector3(0.09, 0.9, 0.09), Color(0.45, 0.28, 0.12))
	handle.position = Vector3(0, 0.45, 0)
	hammer.add_child(handle)
	var head := _box(Vector3(0.5, 0.22, 0.24), Color(0.6, 0.6, 0.65))
	head.position = Vector3(0, 0.92, 0)
	hammer.add_child(head)
	cam.add_child(hammer)

	var ui := CanvasLayer.new()
	label = Label.new()
	label.add_theme_font_size_override("font_size", 48)
	label.position = Vector2(30, 30)
	ui.add_child(label)
	add_child(ui)

	_spawn_nail()

func _spawn_nail() -> void:
	if nail:
		nail.queue_free()
	hits = 0
	nail = Node3D.new()
	nail.set_meta("p", PROTRUDE)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.03
	cm.height = NAIL_LEN
	shaft.mesh = cm
	shaft.material_override = _mat(Color(0.75, 0.75, 0.8))
	nail.add_child(shaft)
	var nh := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.09
	hm.bottom_radius = 0.09
	hm.height = 0.03
	nh.mesh = hm
	nh.material_override = _mat(Color(0.8, 0.8, 0.85))
	nh.position = Vector3(0, NAIL_LEN / 2.0, 0)
	nail.add_child(nh)
	nail.rotation_degrees = Vector3(90, 0, 0)
	nail.position = Vector3(randf_range(-1.5, 1.5), randf_range(1.3, 2.3), 0)
	add_child(nail)
	_place_nail(PROTRUDE)
	cam.look_at(Vector3(nail.position.x, nail.position.y, FACE_Z), Vector3.UP)
	_update_label()

func _place_nail(p: float) -> void:
	nail.position.z = FACE_Z + p - NAIL_LEN / 2.0

func _update_label() -> void:
	label.text = "Clavos: %d / %d" % [done, TOTAL]

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_swing()
	elif ev is InputEventMouseButton:
		if ev.pressed:
			_swing()

func _swing() -> void:
	if swinging or done >= TOTAL:
		return
	swinging = true
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(hammer, "rotation_degrees:x", -60.0, 0.12)
	t.tween_property(hammer, "position:x", 0.05, 0.12)
	t.chain().tween_callback(_impact)
	t.chain().tween_property(hammer, "rotation_degrees:x", 25.0, 0.2)
	t.set_parallel(true)
	t.tween_property(hammer, "position:x", rest_pos.x, 0.2)
	t.chain().tween_callback(func(): swinging = false)

func _impact() -> void:
	hits += 1
	var p := PROTRUDE * (1.0 - float(hits) / HITS_PER_NAIL)
	_place_nail(p)
	var shake := create_tween()
	shake.tween_property(cam, "fov", 66.0, 0.04)
	shake.tween_property(cam, "fov", 70.0, 0.08)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(30)
	if hits >= HITS_PER_NAIL:
		done += 1
		if done >= TOTAL:
			label.text = "¡Clavaste los 1000!"
			nail.queue_free()
		else:
			_spawn_nail()
	
