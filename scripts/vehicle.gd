extends CharacterBody3D
class_name DeliveryVehicle

@export var acceleration := 18.0
@export var max_forward_speed := 26.0
@export var max_reverse_speed := 8.0
@export var steering_rate := 1.65
@export var rolling_drag := 4.5
@export var handbrake_drag := 18.0

var speed := 0.0
var engine_power := 1.0

func _ready() -> void:
    _build_visual()

func _physics_process(delta: float) -> void:
    var throttle := Input.get_action_strength("accelerate")
    var reverse_input := Input.get_action_strength("reverse")
    var steering := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")
    var target_accel := (throttle - reverse_input) * acceleration * engine_power
    speed += target_accel * delta

    var braking := rolling_drag
    if Input.is_action_pressed("handbrake"):
        braking = handbrake_drag
    if absf(throttle - reverse_input) < 0.01:
        speed = move_toward(speed, 0.0, braking * delta)

    speed = clampf(speed, -max_reverse_speed, max_forward_speed)
    var steering_factor := clampf(absf(speed) / 8.0, 0.15, 1.0)
    rotate_y(-steering * steering_rate * steering_factor * delta * signf(speed if absf(speed) > 0.1 else 1.0))

    var forward := -global_transform.basis.z
    velocity.x = forward.x * speed
    velocity.z = forward.z * speed
    velocity.y -= 24.0 * delta
    move_and_slide()

    # Keep the vehicle on the drivable city plane when running without terrain collision.
    if global_position.y < 0.25:
        global_position.y = 0.25
        velocity.y = 0.0

func _build_visual() -> void:
    var body := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.9, 0.8, 4.0)
    body.mesh = mesh
    var paint := StandardMaterial3D.new()
    paint.albedo_color = Color(0.82, 0.10, 0.055)
    paint.metallic = 0.35
    paint.roughness = 0.28
    body.material_override = paint
    body.position.y = 0.65
    add_child(body)

    var cabin := MeshInstance3D.new()
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.45, 0.62, 1.8)
    cabin.mesh = cabin_mesh
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.08, 0.17, 0.22)
    glass.metallic = 0.2
    glass.roughness = 0.16
    cabin.material_override = glass
    cabin.position = Vector3(0, 1.28, -0.25)
    add_child(cabin)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.9, 1.4, 4.0)
    collision.shape = shape
    collision.position.y = 0.7
    add_child(collision)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 7.5, 12.5)
    camera.rotation_degrees = Vector3(-22, 0, 0)
    camera.current = true
    camera.fov = 72
    add_child(camera)
