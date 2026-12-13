extends Node3D

const VEHICLE_SCRIPT := preload("res://scripts/vehicle.gd")
const CITY_CENTER := Vector2(47.9184, 106.9177) # Sukhbaatar Square vicinity

var vehicle: DeliveryVehicle
var money := 25000
var deliveries_done := 0
var mission_target := Vector3(0, 0, -120)
var mission_marker: MeshInstance3D
var hud: Label
var message: Label
var world_root: Node3D

func _ready() -> void:
    _create_lighting()
    _create_fallback_ground()
    _spawn_vehicle()
    _create_mission_marker()
    _create_hud()
    _set_new_mission()

func _process(_delta: float) -> void:
    if vehicle == null:
        return
    _update_hud()
    if vehicle.global_position.distance_to(mission_target) < 8.0:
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
    # Simple fallback only. Replace/cover this with streamed Google 3D Tiles in the editor.
    world_root = Node3D.new()
    world_root.name = "GameplayLayer"
    add_child(world_root)

    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(700, 700)
    ground.mesh = plane
    ground.position.y = -0.12
    var ground_mat := StandardMaterial3D.new()
    ground_mat.albedo_color = Color(0.16, 0.20, 0.18)
    ground.material_override = ground_mat
    world_root.add_child(ground)

    var road := MeshInstance3D.new()
    var road_mesh := BoxMesh.new()
    road_mesh.size = Vector3(18, 0.08, 700)
    road.mesh = road_mesh
    road.position.y = -0.02
    var road_mat := StandardMaterial3D.new()
    road_mat.albedo_color = Color(0.10, 0.11, 0.12)
    road.material_override = road_mat
    world_root.add_child(road)

    for z in range(-330, 340, 18):
        var dash := MeshInstance3D.new()
        var dash_mesh := BoxMesh.new()
        dash_mesh.size = Vector3(0.22, 0.04, 7)
        dash.mesh = dash_mesh
        dash.position = Vector3(0, 0.04, z)
        var dash_mat := StandardMaterial3D.new()
        dash_mat.albedo_color = Color(0.95, 0.82, 0.38)
        dash.material_override = dash_mat
        world_root.add_child(dash)

func _spawn_vehicle() -> void:
    vehicle = CharacterBody3D.new()
    vehicle.set_script(VEHICLE_SCRIPT)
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
    # Demo destination until live Places search is configured.
    var choices: Array[Vector3] = [
        Vector3(-80, 0.12, -150),
        Vector3(90, 0.12, -220),
        Vector3(-120, 0.12, 160),
        Vector3(140, 0.12, 90)
    ]
    mission_target = choices[randi() % choices.size()]
    mission_marker.position = mission_target
    message.text = "Шинэ хүргэлт: ногоон тэмдэглэгээнд очоод E дар."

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
    panel.custom_minimum_size = Vector2(420, 142)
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
    hud.text = "UBDELIVERY  |  Хүргэлт: %d  |  Данс: %s₮  |  Хурд: %d км/ц" % [
        deliveries_done,
        _format_money(money),
        int(absf(vehicle.speed) * 3.6)
    ]

func _format_money(value: int) -> String:
    return str(value)
