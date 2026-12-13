extends VehicleBody3D
class_name DeliveryVehicle

@export var engine_power := 2600.0
@export var max_steering_angle := 0.48
@export var service_brake_force := 38.0
@export var handbrake_force := 65.0

var speed: float:
	get:
		return linear_velocity.length()

func _ready() -> void:
	mass = 1350.0
	linear_damp = 0.08
	angular_damp = 1.8
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, -0.35, 0)
	_build_visual()
	_build_wheels()

func _physics_process(_delta: float) -> void:
	var throttle := Input.get_action_strength("accelerate")
	var reverse_input := Input.get_action_strength("reverse")
	var steering_input := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	var handbrake := Input.is_action_pressed("handbrake")

	engine_force = (throttle - reverse_input) * engine_power
	steering = steering_input * max_steering_angle
	brake = handbrake_force if handbrake else 0.0

	if reverse_input > 0.1 and linear_velocity.length() > 2.0 and linear_velocity.dot(-global_transform.basis.z) > 0.0:
		engine_force = 0.0
		brake = service_brake_force
	elif throttle > 0.1 and linear_velocity.length() > 2.0 and linear_velocity.dot(-global_transform.basis.z) < -0.5:
		engine_force = 0.0
		brake = service_brake_force

func _build_visual() -> void:
	var body := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.9, 0.72, 4.15)
	body.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.78, 0.075, 0.035)
	paint.metallic = 0.45
	paint.roughness = 0.25
	body.material_override = paint
	body.position.y = 0.55
	add_child(body)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.52, 0.72, 1.9)
	cabin.mesh = cabin_mesh
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.035, 0.095, 0.13)
	glass.metallic = 0.35
	glass.roughness = 0.12
	cabin.material_override = glass
	cabin.position = Vector3(0, 1.22, -0.28)
	add_child(cabin)

	_add_lamp(Vector3(-0.62, 0.58, -2.09), Color(1.0, 0.88, 0.65))
	_add_lamp(Vector3(0.62, 0.58, -2.09), Color(1.0, 0.88, 0.65))
	_add_lamp(Vector3(-0.62, 0.58, 2.09), Color(0.85, 0.025, 0.015))
	_add_lamp(Vector3(0.62, 0.58, 2.09), Color(0.85, 0.025, 0.015))

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.85, 0.8, 4.05)
	collision.shape = shape
	collision.position.y = 0.55
	add_child(collision)

	var camera := Camera3D.new()
	camera.position = Vector3(0, 5.8, 10.8)
	camera.rotation_degrees = Vector3(-17, 0, 0)
	camera.current = true
	camera.fov = 70
	add_child(camera)

func _build_wheels() -> void:
	for axle in [-1, 1]:
		for side in [-1, 1]:
			var wheel := VehicleWheel3D.new()
			wheel.name = "Front" if axle == -1 else "Rear"
			wheel.position = Vector3(float(side) * 0.96, -0.02, float(axle) * 1.38)
			wheel.wheel_radius = 0.39
			wheel.wheel_rest_length = 0.18
			wheel.suspension_travel = 0.22
			wheel.suspension_stiffness = 28.0
			wheel.damping_compression = 4.4
			wheel.damping_relaxation = 4.2
			wheel.wheel_friction_slip = 3.2
			wheel.wheel_roll_influence = 0.12
			wheel.use_as_steering = axle == -1
			wheel.use_as_traction = axle == 1
			add_child(wheel)
			_add_wheel_visual(wheel)

func _add_wheel_visual(parent: VehicleWheel3D) -> void:
	var tire := MeshInstance3D.new()
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.37
	tire_mesh.bottom_radius = 0.37
	tire_mesh.height = 0.24
	tire.mesh = tire_mesh
	tire.rotation_degrees.z = 90
	var rubber := StandardMaterial3D.new()
	rubber.albedo_color = Color(0.025, 0.028, 0.03)
	rubber.roughness = 0.95
	tire.material_override = rubber
	parent.add_child(tire)

func _add_lamp(at: Vector3, color: Color) -> void:
	var lamp := MeshInstance3D.new()
	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(0.34, 0.16, 0.06)
	lamp.mesh = lamp_mesh
	lamp.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color * 0.35
	lamp.material_override = material
	add_child(lamp)
