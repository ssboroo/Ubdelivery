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
	var paint := _material(Color(0.82, 0.075, 0.025), 0.55, 0.24)
	var dark := _material(Color(0.035, 0.045, 0.052), 0.15, 0.42)
	var glass := _material(Color(0.025, 0.10, 0.15), 0.5, 0.12)
	var chrome := _material(Color(0.48, 0.53, 0.57), 0.8, 0.2)
	var lamp := _material(Color(0.92, 0.88, 0.72), 0.1, 0.18, Color(0.8, 0.72, 0.5))
	var red_lamp := _material(Color(0.8, 0.018, 0.012), 0.1, 0.2, Color(0.35, 0.008, 0.004))
	_add_box("Lower chassis", Vector3(1.88, 0.34, 4.05), Vector3(0, 0.38, 0), dark)
	_add_box("Sculpted body", Vector3(1.94, 0.66, 4.18), Vector3(0, 0.62, 0), paint)
	_add_box("Front hood", Vector3(1.82, 0.16, 1.15), Vector3(0, 0.99, -1.38), paint)
	_add_box("Rear deck", Vector3(1.82, 0.14, 0.72), Vector3(0, 0.99, 1.66), paint)
	_add_box("Roof", Vector3(1.58, 0.12, 1.85), Vector3(0, 1.72, 0.12), paint)
	_add_box("Windshield", Vector3(1.48, 0.58, 0.055), Vector3(0, 1.39, -0.78), glass)
	_add_box("Rear glass", Vector3(1.43, 0.52, 0.055), Vector3(0, 1.37, 1.12), glass)
	_add_box("Left side glass", Vector3(0.055, 0.48, 1.52), Vector3(-0.79, 1.39, 0.12), glass)
	_add_box("Right side glass", Vector3(0.055, 0.48, 1.52), Vector3(0.79, 1.39, 0.12), glass)
	_add_box("Front bumper", Vector3(1.98, 0.18, 0.16), Vector3(0, 0.36, -2.12), dark)
	_add_box("Rear bumper", Vector3(1.98, 0.18, 0.16), Vector3(0, 0.36, 2.12), dark)
	_add_box("Front grille", Vector3(0.72, 0.22, 0.035), Vector3(0, 0.68, -2.105), chrome)
	_add_box("Front lower intake", Vector3(0.95, 0.09, 0.04), Vector3(0, 0.48, -2.11), dark)
	_add_box("Left mirror", Vector3(0.16, 0.13, 0.22), Vector3(-1.02, 1.27, -0.62), dark)
	_add_box("Right mirror", Vector3(0.16, 0.13, 0.22), Vector3(1.02, 1.27, -0.62), dark)
	_add_box("Left sill", Vector3(0.08, 0.14, 2.65), Vector3(-0.96, 0.38, 0), dark)
	_add_box("Right sill", Vector3(0.08, 0.14, 2.65), Vector3(0.96, 0.38, 0), dark)
	for side in [-1.0, 1.0]:
		_add_box("Headlight", Vector3(0.42, 0.18, 0.07), Vector3(side * 0.65, 0.76, -2.12), lamp)
		_add_box("Tail light", Vector3(0.30, 0.28, 0.07), Vector3(side * 0.70, 0.75, 2.12), red_lamp)
		_add_box("Door handle", Vector3(0.16, 0.035, 0.035), Vector3(side * 0.985, 0.92, 0.48), chrome)
		_add_box("Wheel arch trim front", Vector3(0.045, 0.06, 0.94), Vector3(side * 0.985, 0.45, -1.38), dark)
		_add_box("Wheel arch trim rear", Vector3(0.045, 0.06, 0.94), Vector3(side * 0.985, 0.45, 1.38), dark)
	var roof_light := _material(Color(0.98, 0.72, 0.08), 0.1, 0.2, Color(0.8, 0.42, 0.02))
	_add_box("Delivery roof beacon", Vector3(0.46, 0.10, 0.16), Vector3(0, 1.85, -0.10), roof_light)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.88, 0.88, 4.12)
	collision.shape = shape
	collision.position.y = 0.72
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
			wheel.name = ("Front" if axle == -1 else "Rear") + ("Left" if side == -1 else "Right")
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
	tire.material_override = _material(Color(0.018, 0.021, 0.024), 0.0, 0.92)
	parent.add_child(tire)
	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 0.225
	rim_mesh.bottom_radius = 0.225
	rim_mesh.height = 0.255
	rim.mesh = rim_mesh
	rim.rotation_degrees.z = 90
	rim.material_override = _material(Color(0.58, 0.62, 0.66), 0.85, 0.22)
	parent.add_child(rim)
	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.075
	hub_mesh.bottom_radius = 0.075
	hub_mesh.height = 0.27
	hub.mesh = hub_mesh
	hub.rotation_degrees.z = 90
	hub.material_override = _material(Color(0.16, 0.18, 0.20), 0.7, 0.3)
	parent.add_child(hub)

func _add_box(label: String, dimensions: Vector3, at: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var box := BoxMesh.new()
	box.size = dimensions
	mesh_instance.mesh = box
	mesh_instance.position = at
	mesh_instance.material_override = material
	add_child(mesh_instance)

func _material(color: Color, metal: float, rough: float, glow: Color = Color.BLACK) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = rough
	if glow != Color.BLACK:
		material.emission_enabled = true
		material.emission = glow
	return material
