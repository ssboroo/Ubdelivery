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
	_create_lighting()
	_create_ground()
	_build_real_city()
	_load_real_destinations()
	_spawn_vehicle()
	_create_mission_marker()
	_create_hud()
	_set_new_mission()

func _process(_delta: float) -> void:
	if vehicle == null:
		return
	_update_hud()
	if not active_place.is_empty() and vehicle.global_position.distance_to(mission_target) < 12.0:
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
	plane.size = Vector2(6000, 6000)
	ground_mesh.mesh = plane
	ground_mesh.position.y = -0.2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.27, 0.25)
	mat.roughness = 1.0
	ground_mesh.material_override = mat
	ground.add_child(ground_mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6000, 0.4, 6000)
	collision.shape = shape
	collision.position.y = -0.4
	ground.add_child(collision)
	add_child(ground)

func _load_real_destinations() -> void:
	osm_places = OSMPlaces.new()
	osm_places.name = "OSMPlaces"
	add_child(osm_places)
	osm_places.load_places()

func _spawn_vehicle() -> void:
	vehicle = DeliveryVehicle.new()
	vehicle.name = "PlayerVehicle"
	vehicle.position = (city_builder.spawn_position if city_builder != null and city_builder.road_count > 0 else Vector3(0, 0, 40)) + Vector3(0, 0.7, 0)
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
	hud.text = "UBDELIVERY | Хүргэлт: %d | Данс: %s₮ | Хурд: %d км/ц | Зам: %d | Барилга: %d" % [
		deliveries_done, _format_money(money),
		int(absf(vehicle.speed) * 3.6),
		city_builder.road_count if city_builder != null else 0,
		city_builder.building_count if city_builder != null else 0
	]

func _format_money(value: int) -> String:
	return str(value)
