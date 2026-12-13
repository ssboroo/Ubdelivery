extends Node3D

var vehicle: DeliveryVehicle
var osm_places: OSMPlaces
var city_builder: CityBuilder
var active_place: Dictionary = {}
var money := 25000
var deliveries_done := 0
var mission_target := Vector3.ZERO
var mission_marker: MeshInstance3D
var hud: Label
var message: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_save()
	_create_lighting()
	_create_ground()
	_build_real_city()
	_load_real_destinations()
	_spawn_vehicle()
	_create_mission_marker()
	_create_hud()
	_set_new_mission()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_tree().paused = not get_tree().paused
		if message != null:
			message.text = "ТҮР ЗОГСООСОН — Esc дарж үргэлжлүүл." if get_tree().paused else "Тоглоом үргэлжилж байна."
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	if vehicle == null:
		return
	_update_hud()
	if not active_place.is_empty() and vehicle.global_position.distance_to(mission_target) < 24.0:
		if Input.is_action_just_pressed("interact"):
			_complete_delivery()

func _create_lighting() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.76, 0.88)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.15
	add_child(sun)

func _build_real_city() -> void:
	city_builder = CityBuilder.new()
	city_builder.name = "RealOSMCity"
	add_child(city_builder)
	city_builder.build_from_file()

func _create_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "CityGround"
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(18000, 18000)
	ground_mesh.mesh = plane
	ground_mesh.position.y = -0.2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.27, 0.25)
	mat.roughness = 1.0
	ground_mesh.material_override = mat
	ground.add_child(ground_mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(18000, 0.4, 18000)
	collision.shape = shape
	collision.position.y = -0.4
	ground.add_child(collision)
	add_child(ground)

func _load_real_destinations() -> void:
	osm_places = OSMPlaces.new()
	osm_places.name = "OSMPlaces"
	add_child(osm_places)

func _spawn_vehicle() -> void:
	vehicle = DeliveryVehicle.new()
	vehicle.name = "PlayerVehicle"
	vehicle.position = (city_builder.spawn_position if city_builder != null and city_builder.road_count > 0 else Vector3(0, 0, 40)) + Vector3(0, 0.7, 0)
	if city_builder != null and city_builder.road_count > 0:
		vehicle.rotation.y = city_builder.spawn_yaw
	add_child(vehicle)

func _create_mission_marker() -> void:
	mission_marker = MeshInstance3D.new()
	var marker_mesh := CylinderMesh.new()
	marker_mesh.top_radius = 3.2
	marker_mesh.bottom_radius = 3.2
	marker_mesh.height = 0.25
	mission_marker.mesh = marker_mesh
	var marker_mat := StandardMaterial3D.new()
	marker_mat.albedo_color = Color(0.18, 0.95, 0.38)
	marker_mat.emission_enabled = true
	marker_mat.emission = Color(0.05, 0.5, 0.12)
	mission_marker.material_override = marker_mat
	add_child(mission_marker)

func _set_new_mission() -> void:
	if osm_places == null or osm_places.places.is_empty():
		active_place = {}
		mission_marker.visible = false
		message.text = "Бодит газрын мэдээлэл алга. Эхлээд py tools/fetch_city_data.py ажиллуул."
		return
	active_place = osm_places.random_destination()
	mission_target = osm_places.destination_position(active_place)
	mission_marker.position = mission_target
	mission_marker.visible = true
	message.text = "Хүргэлт: %s — очоод E дар." % str(active_place.get("name", "Нэргүй газар"))

func _complete_delivery() -> void:
	deliveries_done += 1
	money += 12000
	message.text = "Хүргэлт амжилттай! +12,000₮"
	_save_game()
	_set_new_mission()

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.custom_minimum_size = Vector2(460, 150)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 21)
	column.add_child(hud)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(message)
	var controls := Label.new()
	controls.text = "WASD / сум: жолоодох   SPACE: гар тоормос   E: хүргэлт"
	controls.position = Vector2(20, 850)
	layer.add_child(controls)
	var attribution := Label.new()
	attribution.text = "Map data © OpenStreetMap contributors | ODbL"
	attribution.position = Vector2(20, 875)
	layer.add_child(attribution)

func _update_hud() -> void:
	var distance_to_target := int(vehicle.global_position.distance_to(mission_target)) if not active_place.is_empty() else 0
	hud.text = "UBDELIVERY | Хүргэлт: %d | Данс: %s₮ | Хурд: %d км/ц | Зай: %d м | Зам: %d | Барилга: %d" % [
		deliveries_done, _format_money(money),
		int(absf(vehicle.speed) * 3.6), distance_to_target,
		city_builder.road_count if city_builder != null else 0,
		city_builder.building_count if city_builder != null else 0
	]

func _load_save() -> void:
	if not FileAccess.file_exists("user://savegame.json"):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("user://savegame.json"))
	if typeof(parsed) == TYPE_DICTIONARY:
		money = maxi(0, int(parsed.get("money", money)))
		deliveries_done = maxi(0, int(parsed.get("deliveries_done", 0)))

func _save_game() -> void:
	var file := FileAccess.open("user://savegame.json", FileAccess.WRITE)
	if file == null:
		push_warning("Could not save game progress.")
		return
	file.store_string(JSON.stringify({"money": money, "deliveries_done": deliveries_done}))
	file.close()

func _format_money(value: int) -> String:
	return str(value)
