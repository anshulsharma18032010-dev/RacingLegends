extends Node3D

const ROAD_WIDTH := 16.0
const ROAD_LENGTH := 420.0
const PLAYER_Z := 5.0

var speed := 0.0
var max_speed := 72.0
var steer_input := 0.0
var nitro := 100.0
var distance := 0.0
var crashed := false
var traffic: Array[Node3D] = []
var scenery: Array[Node3D] = []
var car: Node3D
var camera: Camera3D
var speed_label: Label
var distance_label: Label
var message_label: Label
var nitro_bar: ProgressBar
var left_down := false
var right_down := false
var gas_down := false
var brake_down := false
var nitro_down := false

func _ready() -> void:
	_build_world()
	_build_player()
	_build_traffic()
	_build_ui()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _mat(color: Color, roughness := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m

func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _build_world() -> void:
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.95)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	sky.environment = env
	add_child(sky)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	var ground := _box(self, Vector3(260, 1, ROAD_LENGTH + 80), Vector3(0, -1.3, -150), _mat(Color(0.20, 0.36, 0.22)))
	ground.name = "Mountain valley ground"
	_box(self, Vector3(ROAD_WIDTH, 0.35, ROAD_LENGTH), Vector3(0, -0.35, -150), _mat(Color(0.19, 0.20, 0.22)))

	# Road shoulders, edge lines and dashed centre markings.
	_box(self, Vector3(0.22, 0.04, ROAD_LENGTH), Vector3(-ROAD_WIDTH / 2 + 0.55, -0.14, -150), _mat(Color(0.96, 0.91, 0.72)))
	_box(self, Vector3(0.22, 0.04, ROAD_LENGTH), Vector3(ROAD_WIDTH / 2 - 0.55, -0.14, -150), _mat(Color(0.96, 0.91, 0.72)))
	for i in range(36):
		_box(self, Vector3(0.16, 0.045, 4.2), Vector3(0, -0.13, 48.0 - i * 11.2), _mat(Color(0.95, 0.93, 0.82)))

	# Stylised Himalayan ridgelines made from low-poly cones.
	for side in [-1.0, 1.0]:
		for i in range(16):
			var mountain := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = randf_range(13.0, 24.0)
			cone.height = randf_range(28.0, 52.0)
			cone.radial_segments = 6
			mountain.mesh = cone
			mountain.material_override = _mat([Color(0.28,0.39,0.34), Color(0.35,0.43,0.39), Color(0.43,0.48,0.44)][i % 3])
			mountain.position = Vector3(side * randf_range(28.0, 58.0), cone.height * 0.5 - 1.0, -i * 25.0 - 25.0)
			mountain.rotation.y = randf_range(-0.3, 0.3)
			add_child(mountain)
			scenery.append(mountain)
	_add_trees()

func _add_trees() -> void:
	for side in [-1.0, 1.0]:
		for i in range(34):
			var tree := Node3D.new()
			tree.position = Vector3(side * randf_range(11.0, 25.0), 0, 55.0 - i * 13.0)
			var trunk := MeshInstance3D.new()
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.18
			trunk_mesh.bottom_radius = 0.28
			trunk_mesh.height = 2.2
			trunk.mesh = trunk_mesh
			trunk.position.y = 1.1
			trunk.material_override = _mat(Color(0.30, 0.19, 0.12))
			tree.add_child(trunk)
			var crown := MeshInstance3D.new()
			var crown_mesh := SphereMesh.new()
			crown_mesh.radius = 1.2
			crown_mesh.height = 2.6
			crown.mesh = crown_mesh
			crown.position.y = 2.8
			crown.scale = Vector3(0.8, 1.4, 0.8)
			crown.material_override = _mat(Color(0.10, 0.29 + randf() * 0.12, 0.17))
			tree.add_child(crown)
			add_child(tree)
			scenery.append(tree)

func _make_car(parent: Node3D, paint: Color) -> Node3D:
	var vehicle := Node3D.new()
	parent.add_child(vehicle)
	var body_mat := _mat(paint, 0.35)
	var glass_mat := _mat(Color(0.10, 0.19, 0.25), 0.18)
	var black := _mat(Color(0.035, 0.04, 0.05))
	_box(vehicle, Vector3(2.05, 0.62, 4.0), Vector3(0, 0.72, 0), body_mat)
	_box(vehicle, Vector3(1.55, 0.72, 1.85), Vector3(0, 1.34, 0.35), glass_mat)
	_box(vehicle, Vector3(1.72, 0.12, 0.65), Vector3(0, 1.75, -0.35), body_mat)
	for x in [-1.0, 1.0]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.42
			wheel_mesh.bottom_radius = 0.42
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI / 2
			wheel.position = Vector3(x, 0.48, z)
			wheel.material_override = black
			vehicle.add_child(wheel)
	for x in [-0.68, 0.68]:
		_box(vehicle, Vector3(0.34, 0.18, 0.08), Vector3(x, 0.82, -2.03), _mat(Color(1.0, 0.86, 0.55), 0.3))
		_box(vehicle, Vector3(0.34, 0.18, 0.08), Vector3(x, 0.82, 2.03), _mat(Color(0.8, 0.06, 0.04), 0.3))
	return vehicle

func _build_player() -> void:
	car = _make_car(self, Color(0.82, 0.08, 0.055))
	car.position = Vector3(0, 0, PLAYER_Z)
	camera = Camera3D.new()
	camera.position = Vector3(0, 6.2, 13.5)
	camera.rotation_degrees = Vector3(-17, 0, 0)
	camera.current = true
	car.add_child(camera)
	camera.position = Vector3(0, 5.4, 12.5)
	camera.look_at(Vector3(0, 0.8, -7), Vector3.UP)

func _build_traffic() -> void:
	for i in range(9):
		var npc := _make_car(self, [Color(0.08,0.28,0.78), Color(0.85,0.72,0.12), Color(0.75,0.76,0.78)][i % 3])
		npc.scale = Vector3(0.88, 0.88, 0.88)
		npc.position = Vector3([-4.5, 0.0, 4.5][i % 3], 0, -28.0 - i * 39.0)
		traffic.append(npc)

func _make_button(parent: Control, label: String, pos: Vector2, size: Vector2, down: Callable, up: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 25)
	b.modulate = Color(1, 1, 1, 0.88)
	b.button_down.connect(down)
	b.button_up.connect(up)
	parent.add_child(b)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := Control.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(panel)

	speed_label = Label.new()
	speed_label.position = Vector2(28, 22)
	speed_label.add_theme_font_size_override("font_size", 30)
	speed_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(speed_label)
	distance_label = Label.new()
	distance_label.position = Vector2(28, 62)
	distance_label.add_theme_font_size_override("font_size", 20)
	distance_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(distance_label)
	nitro_bar = ProgressBar.new()
	nitro_bar.position = Vector2(28, 100)
	nitro_bar.size = Vector2(190, 18)
	nitro_bar.max_value = 100
	nitro_bar.show_percentage = false
	panel.add_child(nitro_bar)

	_make_button(panel, "◀", Vector2(25, 560), Vector2(100, 105), func(): left_down = true, func(): left_down = false)
	_make_button(panel, "▶", Vector2(140, 560), Vector2(100, 105), func(): right_down = true, func(): right_down = false)
	_make_button(panel, "BRAKE", Vector2(820, 570), Vector2(120, 90), func(): brake_down = true, func(): brake_down = false)
	_make_button(panel, "GAS", Vector2(960, 535), Vector2(135, 125), func(): gas_down = true, func(): gas_down = false)
	_make_button(panel, "NITRO", Vector2(820, 465), Vector2(120, 78), func(): nitro_down = true, func(): nitro_down = false)

	message_label = Label.new()
	message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	message_label.position = Vector2(-250, -45)
	message_label.size = Vector2(500, 90)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 34)
	message_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(message_label)

func _process(delta: float) -> void:
	if crashed:
		return
	steer_input = Input.get_axis("ui_left", "ui_right")
	if left_down:
		steer_input = -1.0
	elif right_down:
		steer_input = 1.0

	if gas_down or Input.is_key_pressed(KEY_UP):
		speed = move_toward(speed, max_speed, 28.0 * delta)
	else:
		speed = move_toward(speed, 24.0, 7.0 * delta)
	if brake_down or Input.is_key_pressed(KEY_DOWN):
		speed = move_toward(speed, 0.0, 52.0 * delta)
	if nitro_down and nitro > 0.0:
		speed = min(speed + 32.0 * delta, max_speed + 28.0)
		nitro = max(nitro - 28.0 * delta, 0.0)
	else:
		nitro = min(nitro + 7.0 * delta, 100.0)

	car.position.x = clamp(car.position.x + steer_input * (5.5 + speed * 0.055) * delta, -6.3, 6.3)
	car.rotation.z = lerp(car.rotation.z, -steer_input * 0.12, 7.0 * delta)
	distance += speed * delta * 0.055
	for npc in traffic:
		npc.position.z += speed * delta
		if npc.position.z > 18.0:
			npc.position.z = -randf_range(300.0, 420.0)
			npc.position.x = [-4.5, 0.0, 4.5][randi() % 3]
		if abs(npc.position.z - car.position.z) < 2.7 and abs(npc.position.x - car.position.x) < 1.65:
			_crash()
			return
	for item in scenery:
		item.position.z += speed * delta
		if item.position.z > 70.0:
			item.position.z -= 440.0
	speed_label.text = "SPEED  %03d km/h" % int(speed * 2.1)
	distance_label.text = "DISTANCE  %.2f km" % distance
	nitro_bar.value = nitro

func _crash() -> void:
	crashed = true
	speed = 0.0
	message_label.text = "CRASH!\nTap to restart"
	message_label.mouse_filter = Control.MOUSE_FILTER_STOP
	message_label.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			get_tree().reload_current_scene()
		if event is InputEventScreenTouch and event.pressed:
			get_tree().reload_current_scene()
	)
