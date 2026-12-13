extends Node3D

const CITY_ORIGIN := Vector2(47.9184, 106.9177) # Sukhbaatar Square vicinity

var vehicle: DeliveryVehicle
var osm_places: OSMPlaces
var active_place: Dictionary = {}
var money := 25000
var deliveries_done := 0
var mission_target := Vector3.ZERO
var mission_marker: MeshInstance3D
var hud: Label
var message: Label
var world_root: Node3D

func _ready() -> void:
    _create_lighting()
    _create_fallback_ground()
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

func _create_fallback_ground() -> void:
    # Temporary gameplay floor. The Google Photorealistic 3D Tiles scene is
    # installed through the Cesium GDExtension following MAP_SETUP.md.
    world_root = Node3D.new()
    world_root.name = "GameplayLayer"
    add_child(world_root)
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(1200, 1200)
    ground.mesh = plane
    ground.position.y = -0.12
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.16, 0.20, 0.18)
    ground.material_override = ground_mat
    world_root.add_child(ground)

func _load_real_destinations() -> void:
    osm_places = OSMPlaces.new()
    osm_places.name = "OSMPlaces"
    add_child(osm_places)
    osm_places.load_places()

func _spawn_vehicle() -> void:
    vehicle = DeliveryVehicle.new()
    vehicle.name = "PlayerVehicle"
    vehicle.position = Vector3(0, 0.3, 40)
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
        message.text = "Бодит газрын цэг алга. README-ийн дагуу py tools/fetch_osm_ub.py ажиллуул."
        return

    active_place = osm_places.random_destination()
    mission_target = osm_places.destination_position(active_place)
    mission_marker.position = mission_target
    mission_marker.visible = true
    var place_name := str(active_place.get("name", "Нэргүй газар"))
    var category := str(active_place.get("category", "place"))
    message.text = "Хүргэлт: %s (%s) — очоод E дар." % [place_name, category]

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

func _update_hud() -> void:
    hud.text = "UBDELIVERY  |  Хүргэлт: %d  |  Данс: %s₮  |  Хурд: %d км/ц  |  POI: %d" % [
        deliveries_done,
        _format_money(money),
        int(absf(vehicle.speed) * 3.6),
        osm_places.places.size() if osm_places != null else 0
    ]

func _format_money(value: int) -> String:
    return str(value)
