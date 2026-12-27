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
var nitro_flames: Array[MeshInstance3D] = []
var progress_label: Label
var race_hud_panel: PanelContainer
var left_down := false
var right_down := false
var gas_down := false
var brake_down := false
var nitro_down := false
var game_started := false
var menu_layer: CanvasLayer
var menu_root: Control
var coins := 2500
var selected_car := "Toyota GR Supra"
var selected_track := "Himalayan Pass"
var owned_cars: Array = ["Toyota GR Supra"]
var upgrades := {"Engine": 0, "Tires": 0, "Drivetrain": 0, "Suspension": 0, "PRO": 0}
var daily_claimed_date := ""
var drift_score := 0
var race_time := 0.0
var race_mode := "Career"
var race_reward_claimed := false
const TRACKS := ["Himalayan Pass", "Tokyo Neon Run", "Venice Coastline", "Iceland Ring", "Nevada Desert"]
const CARS := [["Toyota GR Supra", "Toyota", 0, 78], ["BMW M4 Competition", "BMW", 4200, 82], ["Porsche 911 GT3 RS", "Porsche", 9000, 91], ["Audi R8 V10 Performance", "Audi", 11000, 94], ["Nissan GT-R Nismo", "Nissan", 12500, 96], ["Chevrolet Corvette Z06", "Chevrolet", 15000, 99], ["Ford Mustang Shelby GT500", "Ford", 16500, 101], ["Mercedes-AMG GT R", "Mercedes-AMG", 19000, 104], ["McLaren 570S", "McLaren", 22000, 108], ["Lamborghini Huracan EVO", "Lamborghini", 28000, 112], ["Ferrari 488 Pista", "Ferrari", 32000, 115], ["Porsche 918 Spyder", "Porsche", 38000, 119], ["McLaren 720S", "McLaren", 44000, 123], ["Lamborghini Aventador SVJ", "Lamborghini", 50000, 126], ["Ferrari SF90 Stradale", "Ferrari", 56000, 130], ["Bugatti Chiron", "Bugatti", 68000, 138], ["Koenigsegg Jesko", "Koenigsegg", 82000, 145], ["Pagani Huayra", "Pagani", 90000, 142], ["Aston Martin Valkyrie", "Aston Martin", 96000, 148], ["Rimac Nevera", "Rimac", 105000, 150]]

func _ready() -> void:
	# Bring up the interface first so a 3D setup problem cannot leave
	# the player staring at the renderer's plain blue clear colour.
	_load_progress()
	_build_ui()
	_build_menu()
	_show_home()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	# Build the 3D scene after the menu is already visible.
	_build_world()
	_build_player()
	_build_nitro_effects()
	_build_traffic()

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
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.8
	env.glow_bloom = 0.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.72, 0.82)
	env.fog_density = 0.004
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
	_add_roadside_details()

func _add_trees() -> void:
	# GPU-instanced tree geometry: two draw groups instead of hundreds of nodes.
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.2
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.2
	crown_mesh.height = 2.6
	var trunks := MultiMesh.new()
	trunks.transform_format = MultiMesh.TRANSFORM_3D
	trunks.mesh = trunk_mesh
	trunks.instance_count = 68
	var crowns := MultiMesh.new()
	crowns.transform_format = MultiMesh.TRANSFORM_3D
	crowns.mesh = crown_mesh
	crowns.instance_count = 68
	var index := 0
	for side in [-1.0, 1.0]:
		for i in range(34):
			var x := side * randf_range(11.0, 25.0)
			var z := 55.0 - i * 13.0
			var green := randf_range(0.29, 0.43)
			trunks.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(x, 1.1, z)))
			crowns.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3(0.8, 1.4, 0.8)), Vector3(x, 2.8, z)))
			index += 1
	var trunk_instance := MultiMeshInstance3D.new()
	trunk_instance.multimesh = trunks
	trunk_instance.material_override = _mat(Color(0.30, 0.19, 0.12))
	add_child(trunk_instance)
	scenery.append(trunk_instance)
	var crown_instance := MultiMeshInstance3D.new()
	crown_instance.multimesh = crowns
	crown_instance.material_override = _mat(Color(0.10, 0.36, 0.19), 0.92)
	add_child(crown_instance)
	scenery.append(crown_instance)

func _add_roadside_details() -> void:
	var rail_mat := _mat(Color(0.34, 0.39, 0.44), 0.38)
	var post_mat := _mat(Color(0.22, 0.26, 0.30), 0.48)
	var sign_mat := _mat(Color(0.04, 0.24, 0.34), 0.42)
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.18, 0.42, ROAD_LENGTH), Vector3(side * 9.0, 0.52, -150.0), rail_mat)
		for i in range(42):
			var z := 48.0 - i * 9.5
			_box(self, Vector3(0.22, 0.95, 0.22), Vector3(side * 9.0, 0.35, z), post_mat)
			if i % 7 == 0:
				var sign := _box(self, Vector3(0.12, 1.15, 2.1), Vector3(side * 10.8, 2.0, z - 3.0), sign_mat)
				sign.rotation.y = PI / 2.0 if side < 0.0 else -PI / 2.0
				_box(self, Vector3(0.08, 0.12, 1.5), Vector3(side * 10.70, 2.05, z - 3.0), _mat(Color(0.2, 0.85, 1.0), 0.25))

func _make_car(parent: Node3D, paint: Color) -> Node3D:
	var vehicle := Node3D.new()
	parent.add_child(vehicle)
	var body_mat := _mat(paint, 0.24)
	body_mat.metallic = 0.32
	body_mat.clearcoat_enabled = true
	body_mat.clearcoat = 0.65
	body_mat.clearcoat_roughness = 0.18
	var glass_mat := _mat(Color(0.035, 0.095, 0.14), 0.12)
	var black := _mat(Color(0.018, 0.022, 0.028), 0.62)
	var metal := _mat(Color(0.62, 0.68, 0.72), 0.22)
	var lamp := _mat(Color(0.78, 0.91, 1.0), 0.12)
	var red := _mat(Color(0.95, 0.025, 0.018), 0.18)
	# Layered body, bonnet, cabin and rear deck create a more car-like silhouette.
	_box(vehicle, Vector3(2.05, 0.52, 4.15), Vector3(0, 0.68, 0), body_mat)
	_box(vehicle, Vector3(1.88, 0.22, 1.12), Vector3(0, 0.91, -1.35), body_mat)
	_box(vehicle, Vector3(1.88, 0.18, 0.95), Vector3(0, 0.88, 1.42), body_mat)
	_box(vehicle, Vector3(1.48, 0.68, 1.82), Vector3(0, 1.18, 0.20), glass_mat)
	_box(vehicle, Vector3(1.55, 0.10, 1.72), Vector3(0, 1.55, 0.20), body_mat)
	_box(vehicle, Vector3(1.58, 0.08, 0.46), Vector3(0, 1.13, -0.78), glass_mat)
	_box(vehicle, Vector3(1.58, 0.08, 0.42), Vector3(0, 1.13, 1.08), glass_mat)
	_box(vehicle, Vector3(2.18, 0.10, 0.28), Vector3(0, 0.40, -2.12), black)
	_box(vehicle, Vector3(1.90, 0.12, 0.25), Vector3(0, 0.40, 2.12), black)
	for side in [-1.0, 1.0]:
		_box(vehicle, Vector3(0.12, 0.16, 2.9), Vector3(side * 0.99, 0.43, 0), black)
		_box(vehicle, Vector3(0.24, 0.12, 0.24), Vector3(side * 1.08, 1.13, -0.45), body_mat)
		for z in [-1.30, 1.30]:
			var wheel := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.43
			wm.bottom_radius = 0.43
			wm.height = 0.30
			wheel.mesh = wm
			wheel.rotation.z = PI / 2
			wheel.position = Vector3(side * 1.02, 0.48, z)
			wheel.material_override = black
			vehicle.add_child(wheel)
			var rim := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.25
			rm.bottom_radius = 0.25
			rm.height = 0.32
			rim.mesh = rm
			rim.rotation.z = PI / 2
			rim.position = wheel.position
			rim.material_override = metal
			vehicle.add_child(rim)
		_box(vehicle, Vector3(0.46, 0.13, 0.08), Vector3(side * 0.64, 0.78, -2.10), lamp)
		_box(vehicle, Vector3(0.40, 0.13, 0.08), Vector3(side * 0.64, 0.77, 2.10), red)
	_box(vehicle, Vector3(0.75, 0.20, 0.08), Vector3(0, 0.60, -2.15), black)
	_box(vehicle, Vector3(1.70, 0.08, 0.24), Vector3(0, 1.30, 1.82), black)
	return vehicle

func _build_player() -> void:
	car = _make_car(self, _paint_for_selected())
	car.position = Vector3(0, 0, PLAYER_Z)
	camera = Camera3D.new()
	camera.position = Vector3(0, 6.2, 13.5)
	camera.rotation_degrees = Vector3(-17, 0, 0)
	camera.current = true
	car.add_child(camera)
	camera.position = Vector3(0, 5.4, 12.5)
	camera.fov = 74.0
	camera.look_at(Vector3(0, 0.8, -7), Vector3.UP)

func _build_nitro_effects() -> void:
	for side in [-0.48, 0.48]:
		var flame := MeshInstance3D.new()
		var flame_mesh := SphereMesh.new()
		flame_mesh.radius = 0.22
		flame_mesh.height = 0.72
		flame.mesh = flame_mesh
		flame.position = Vector3(side, 0.55, 2.28)
		flame.scale = Vector3(0.65, 1.35, 0.65)
		var flame_mat := StandardMaterial3D.new()
		flame_mat.albedo_color = Color(0.08, 0.65, 1.0, 0.82)
		flame_mat.emission_enabled = true
		flame_mat.emission = Color(0.02, 0.38, 1.0)
		flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flame.material_override = flame_mat
		flame.visible = false
		car.add_child(flame)
		nitro_flames.append(flame)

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

	progress_label = Label.new()
	progress_label.position = Vector2(980, 24)
	progress_label.add_theme_font_size_override("font_size", 24)
	progress_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(progress_label)

	message_label = Label.new()
	message_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	message_label.position = Vector2(-250, -45)
	message_label.size = Vector2(500, 90)
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.add_theme_font_size_override("font_size", 34)
	message_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(message_label)

func _process(delta: float) -> void:
	if crashed or not game_started:
		return
	race_time += delta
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
	car.rotation.y = lerp(car.rotation.y, -steer_input * 0.055, 5.0 * delta)
	if camera:
		camera.fov = lerpf(camera.fov, 82.0 if nitro_down and nitro > 0.0 else 74.0, 3.5 * delta)
	for flame in nitro_flames:
		flame.visible = nitro_down and nitro > 0.0
		flame.scale.y = randf_range(1.0, 1.8) if flame.visible else 0.0
	distance += speed * delta * 0.055
	for npc in traffic:
		npc.position.z += speed * delta
		if npc.position.z > 18.0:
			npc.position.z = -randf_range(300.0, 420.0)
			npc.position.x = [-4.5, 0.0, 4.5][randi() % 3]
		if abs(npc.position.z - car.position.z) < 2.15 and abs(npc.position.x - car.position.x) < 1.35:
			_crash()
			return
	for item in scenery:
		item.position.z += speed * delta
		if item.position.z > 70.0:
			item.position.z -= 440.0
	speed_label.text = "SPEED  %03d km/h" % int(speed * 2.1)
	distance_label.text = "DISTANCE  %.2f km   DRIFT %d" % [distance, drift_score]
	nitro_bar.value = nitro
	progress_label.text = "%d%%" % int(clampf(distance / 2.0 * 100.0, 0.0, 100.0))
	if abs(steer_input) > 0.6 and speed > 38.0:
		drift_score += int(delta * speed * 0.7)
	if distance >= 2.0:
		_finish_race()

func _crash() -> void:
	if crashed:
		return
	crashed = true
	game_started = false
	speed = 0.0
	coins += 150 + int(distance * 100.0) + int(drift_score / 10)
	_save_progress()
	menu_layer.visible = true
	var col := _page("RACE OVER")
	var info := Label.new()
	info.text = "Traffic collision. Distance: %.2f km. Credits earned: %d" % [distance, 150 + int(distance * 100.0) + int(drift_score / 10)]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(info)
	_add_menu_button(col, "RETRY RACE", func(): _start_race(race_mode))
	_add_menu_button(col, "MAIN MENU", _show_home)

func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("user://racing_legends.cfg") == OK:
		coins = int(cfg.get_value("career", "coins", 2500))
		selected_car = str(cfg.get_value("garage", "selected_car", "Toyota GR Supra"))
		selected_track = str(cfg.get_value("career", "track", "Himalayan Pass"))
		owned_cars = cfg.get_value("garage", "owned_cars", ["Toyota GR Supra"])
		upgrades = cfg.get_value("garage", "upgrades", upgrades)
		daily_claimed_date = str(cfg.get_value("rewards", "daily_date", ""))

func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("career", "coins", coins)
	cfg.set_value("career", "track", selected_track)
	cfg.set_value("garage", "selected_car", selected_car)
	cfg.set_value("garage", "owned_cars", owned_cars)
	cfg.set_value("garage", "upgrades", upgrades)
	cfg.set_value("rewards", "daily_date", daily_claimed_date)
	cfg.save("user://racing_legends.cfg")

func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 5
	add_child(menu_layer)
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(menu_root)

func _clear_menu() -> void:
	for child in menu_root.get_children():
		child.queue_free()

func _page(title_text: String) -> VBoxContainer:
	_clear_menu()
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.045, 0.075, 0.97)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 610)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var heading := Label.new()
	heading.text = title_text
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	col.add_child(heading)
	return col

func _add_menu_button(col: VBoxContainer, caption: String, action: Callable) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(620, 46)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(action)
	col.add_child(b)

func _show_home() -> void:
	game_started = false
	menu_layer.visible = true
	var col := _page("RACING LEGENDS")
	var stats := Label.new()
	stats.text = "CAREER   •   %d CREDITS   •   %d VEHICLES" % [coins, owned_cars.size()]
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(stats)
	_add_menu_button(col, "CAREER MODE — Start race", func(): _start_race("Career"))
	_add_menu_button(col, "GARAGE — Cars, motorcycles and upgrades", _show_garage)
	_add_menu_button(col, "WORLD TOUR — Choose a location", _show_tracks)
	_add_menu_button(col, "SPECIAL EVENTS — Time trial / Drift / Stunt", _show_events)
	_add_menu_button(col, "DAILY REWARD", _claim_daily)
	_add_menu_button(col, "PROFILE & ACHIEVEMENTS", _show_profile)
	var footer := Label.new()
	footer.text = "Single-player only • No multiplayer"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(footer)

func _show_garage() -> void:
	game_started = false
	menu_layer.visible = true
	_clear_menu()

	var shade := ColorRect.new()
	shade.color = Color(0.012, 0.018, 0.035, 0.94)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(shade)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_root.add_child(root)

	var header := Label.new()
	header.text = "RACING LEGENDS     /     SHOWROOM"
	header.position = Vector2(34, 20)
	header.add_theme_font_size_override("font_size", 27)
	header.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0))
	root.add_child(header)

	var balance := Label.new()
	balance.text = "%d CR     •     %d / %d CARS OWNED" % [coins, owned_cars.size(), CARS.size()]
	balance.position = Vector2(780, 27)
	balance.size = Vector2(450, 38)
	balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	balance.add_theme_font_size_override("font_size", 18)
	balance.add_theme_color_override("font_color", Color(0.35, 0.88, 1.0))
	root.add_child(balance)

	var car_name := Label.new()
	car_name.text = selected_car.to_upper()
	car_name.position = Vector2(34, 100)
	car_name.size = Vector2(520, 55)
	car_name.add_theme_font_size_override("font_size", 34)
	car_name.add_theme_color_override("font_color", Color.WHITE)
	root.add_child(car_name)

	var maker_text := "PERFORMANCE MACHINE  •  " + selected_track.to_upper()
	for item in CARS:
		if item[0] == selected_car:
			maker_text = str(item[1]).to_upper() + "  •  PERFORMANCE CLASS"
			break
	var subtitle := Label.new()
	subtitle.text = maker_text
	subtitle.position = Vector2(36, 151)
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", Color(0.52, 0.66, 0.78))
	root.add_child(subtitle)

	var stats_panel := PanelContainer.new()
	stats_panel.position = Vector2(30, 225)
	stats_panel.size = Vector2(270, 245)
	var stats_style := StyleBoxFlat.new()
	stats_style.bg_color = Color(0.035, 0.065, 0.10, 0.92)
	stats_style.border_color = Color(0.10, 0.55, 0.78, 0.75)
	stats_style.set_border_width_all(1)
	stats_style.set_corner_radius_all(10)
	stats_panel.add_theme_stylebox_override("panel", stats_style)
	root.add_child(stats_panel)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	stats_panel.add_child(stats)
	var stats_title := Label.new()
	stats_title.text = "VEHICLE SPECIFICATIONS"
	stats_title.add_theme_font_size_override("font_size", 16)
	stats_title.add_theme_color_override("font_color", Color(0.35, 0.85, 1.0))
	stats.add_child(stats_title)

	var selected_speed := 78
	for item in CARS:
		if item[0] == selected_car:
			selected_speed = int(item[3])
			break
	var stat_values := [
		["TOP SPEED", clampf(float(selected_speed) / 150.0, 0.1, 1.0)],
		["ACCELERATION", clampf(0.48 + float(upgrades.get("Engine", 0)) * 0.08, 0.1, 1.0)],
		["HANDLING", clampf(0.55 + float(upgrades.get("Tires", 0)) * 0.07, 0.1, 1.0)],
		["NITRO", clampf(0.60 + float(upgrades.get("PRO", 0)) * 0.06, 0.1, 1.0)]
	]
	for stat in stat_values:
		var line := VBoxContainer.new()
		line.add_theme_constant_override("separation", 3)
		var caption := Label.new()
		caption.text = str(stat[0])
		caption.add_theme_font_size_override("font_size", 12)
		caption.add_theme_color_override("font_color", Color(0.70, 0.78, 0.86))
		line.add_child(caption)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(220, 13)
		bar.max_value = 1.0
		bar.value = float(stat[1])
		bar.show_percentage = false
		line.add_child(bar)
		stats.add_child(line)

	var showroom_hint := Label.new()
	showroom_hint.text = "SELECT A CAR BELOW TO VIEW ITS PERFORMANCE"
	showroom_hint.position = Vector2(330, 420)
	showroom_hint.size = Vector2(600, 28)
	showroom_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	showroom_hint.add_theme_font_size_override("font_size", 14)
	showroom_hint.add_theme_color_override("font_color", Color(0.60, 0.76, 0.88))
	root.add_child(showroom_hint)

	var strip_panel := PanelContainer.new()
	strip_panel.position = Vector2(24, 500)
	strip_panel.size = Vector2(1230, 166)
	var strip_style := StyleBoxFlat.new()
	strip_style.bg_color = Color(0.02, 0.035, 0.06, 0.97)
	strip_style.border_color = Color(0.12, 0.34, 0.48, 0.8)
	strip_style.set_border_width_all(1)
	strip_style.set_corner_radius_all(8)
	strip_panel.add_theme_stylebox_override("panel", strip_style)
	root.add_child(strip_panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strip_panel.add_child(scroll)
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	scroll.add_child(cards)

	for item in CARS:
		var vehicle_name: String = item[0]
		var maker: String = item[1]
		var price: int = item[2]
		var speed_value: int = item[3]
		var is_owned := owned_cars.has(vehicle_name)
		var card := Button.new()
		card.custom_minimum_size = Vector2(205, 128)
		card.text = ("★  " if selected_car == vehicle_name else "") + vehicle_name + "\n" + maker.to_upper() + "\n" + str(int(speed_value * 2.1)) + " KM/H\n" + ("OWNED  •  SELECT" if is_owned else str(price) + " CR")
		card.add_theme_font_size_override("font_size", 13)
		if selected_car == vehicle_name:
			card.modulate = Color(0.50, 0.88, 1.0)
		card.pressed.connect(func(): _buy_or_select(vehicle_name, price, speed_value))
		cards.add_child(card)

	var upgrades_button := Button.new()
	upgrades_button.text = "UPGRADES"
	upgrades_button.position = Vector2(965, 115)
	upgrades_button.size = Vector2(250, 48)
	upgrades_button.pressed.connect(_show_upgrades)
	root.add_child(upgrades_button)

	var back_button := Button.new()
	back_button.text = "‹  BACK"
	back_button.position = Vector2(965, 175)
	back_button.size = Vector2(250, 44)
	back_button.pressed.connect(_show_home)
	root.add_child(back_button)

func _buy_or_select(vehicle_name: String, price: int, speed_value: int) -> void:
	if not owned_cars.has(vehicle_name):
		if coins < price:
			_show_message("Not enough credits. Complete more races.")
			return
		coins -= price
		owned_cars.append(vehicle_name)
	selected_car = vehicle_name
	max_speed = float(speed_value)
	_save_progress()
	_show_garage()

func _show_upgrades() -> void:
	var col := _page("UPGRADES — " + selected_car)
	var info := Label.new()
	info.text = "Each upgrade costs 900 credits. Five levels per part."
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(info)
	for part in ["Engine", "Tires", "Drivetrain", "Suspension", "PRO"]:
		var level := int(upgrades.get(part, 0))
		_add_menu_button(col, "%s  •  Level %d  •  Upgrade" % [part, level], func(): _upgrade_part(part))
	_add_menu_button(col, "BACK TO GARAGE", _show_garage)

func _upgrade_part(part: String) -> void:
	if coins < 900 or int(upgrades.get(part, 0)) >= 5:
		_show_message("Need 900 credits or this part is already maxed.")
		return
	coins -= 900
	upgrades[part] = int(upgrades.get(part, 0)) + 1
	_save_progress()
	_show_upgrades()

func _show_tracks() -> void:
	var col := _page("WORLD TOUR")
	for track in TRACKS:
		_add_menu_button(col, track + ("  ✓" if selected_track == track else ""), func(): _choose_track(track))
	_add_menu_button(col, "BACK", _show_home)

func _choose_track(track: String) -> void:
	selected_track = track
	_save_progress()
	_show_tracks()

func _show_events() -> void:
	var col := _page("SPECIAL EVENTS")
	_add_menu_button(col, "TIME-LIMITED TIME TRIAL", func(): _start_race("Time Trial"))
	_add_menu_button(col, "DRIFT ATTACK", func(): _start_race("Drift Attack"))
	_add_menu_button(col, "NITRO CHALLENGE", func(): _start_race("Nitro Challenge"))
	_add_menu_button(col, "STUNT RUN", func(): _start_race("Stunt Run"))
	_add_menu_button(col, "CAR MASTERY", func(): _start_race("Car Mastery"))
	_add_menu_button(col, "BACK", _show_home)

func _claim_daily() -> void:
	var today := Time.get_date_string_from_system()
	if daily_claimed_date == today:
		_show_message("Daily reward already collected. Come back tomorrow.")
		return
	daily_claimed_date = today
	coins += 1200
	_save_progress()
	_show_message("Daily reward: 1,200 credits!")

func _show_profile() -> void:
	var col := _page("RACER PROFILE")
	var info := Label.new()
	info.text = "ROOKIE RACER\nGarage vehicles: %d\nCredits: %d\nAchievements:\n• First ride\n• Garage collector\n• Drift apprentice" % [owned_cars.size(), coins]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 22)
	col.add_child(info)
	_add_menu_button(col, "BACK", _show_home)

func _show_message(message: String) -> void:
	var col := _page("RACING LEGENDS")
	var info := Label.new()
	info.text = message
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(info)
	_add_menu_button(col, "CONTINUE", _show_home)

func _paint_for_selected() -> Color:
	var palette := [Color(0.86, 0.04, 0.035), Color(0.03, 0.22, 0.82), Color(0.92, 0.72, 0.08), Color(0.72, 0.75, 0.78), Color(0.04, 0.52, 0.35)]
	for item in CARS:
		if item[0] == selected_car:
			return palette[CARS.find(item) % palette.size()]
	return palette[0]

func _start_race(mode: String) -> void:
	race_mode = mode
	race_reward_claimed = false
	race_time = 0.0
	drift_score = 0
	distance = 0.0
	speed = 0.0
	nitro = 100.0
	crashed = false
	game_started = true
	menu_layer.visible = false
	message_label.text = ""
	for flame in nitro_flames:
		flame.visible = false
		flame.scale.y = 0.0
	var base_speed := 72.0
	for item in CARS:
		if item[0] == selected_car:
			base_speed = float(item[3])
			break
	var engine_bonus := int(upgrades.get("Engine", 0)) * 3
	var pro_bonus := int(upgrades.get("PRO", 0)) * 2
	max_speed = base_speed + float(engine_bonus + pro_bonus)
	car.position = Vector3(0, 0, PLAYER_Z)
	car.rotation = Vector3.ZERO
	for i in range(traffic.size()):
		traffic[i].position.z = -28.0 - i * 39.0

func _finish_race() -> void:
	if race_reward_claimed:
		return
	race_reward_claimed = true
	game_started = false
	menu_layer.visible = true
	speed = 0.0
	var reward := 800 + int(drift_score / 4)
	coins += reward
	_save_progress()
	var col := _page("EVENT COMPLETE!")
	var info := Label.new()
	info.text = "%s\nTrack: %s\nTime: %.1f sec\nDrift score: %d\nReward: %d credits" % [race_mode, selected_track, race_time, drift_score, reward]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 22)
	col.add_child(info)
	_add_menu_button(col, "RACE AGAIN", func(): _start_race(race_mode))
	_add_menu_button(col, "MAIN MENU", _show_home)
