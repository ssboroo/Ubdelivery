extends Node3D
class_name CityBuilder

const ORIGIN_LAT := 47.9184
const ORIGIN_LON := 106.9177
const METERS_PER_DEGREE := 111320.0
const ROAD_WIDTHS := {
	"motorway": 15.0, "trunk": 13.0, "primary": 11.0,
	"secondary": 9.0, "tertiary": 7.5, "residential": 6.0,
	"unclassified": 5.5, "service": 4.0, "living_street": 4.5,
	"pedestrian": 3.0, "track": 3.0
}

var road_count := 0
var building_count := 0
var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0
var nearest_spawn_distance := INF
var road_material: StandardMaterial3D

func _ready() -> void:
	road_material = StandardMaterial3D.new()
	road_material.albedo_color = Color(0.105, 0.115, 0.12)
	road_material.roughness = 0.96

func build_from_file(path := "res://data/ub_city_data.json") -> bool:
	if not FileAccess.file_exists(path):
		push_warning("City data missing. Run: py tools/fetch_city_data.py")
		return false
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid city data JSON.")
		return false
	var roads: Array = parsed.get("roads", [])
	for road in roads:
		if typeof(road) == TYPE_DICTIONARY:
			_build_road(road)
	for building in parsed.get("buildings", []):
		if typeof(building) == TYPE_DICTIONARY:
			_build_building(building)
	print("Built %d real OSM road ways and %d building footprints." % [road_count, building_count])
	return road_count > 0

func geo_to_local(latitude: float, longitude: float) -> Vector3:
	var east := (longitude - ORIGIN_LON) * METERS_PER_DEGREE * cos(deg_to_rad(ORIGIN_LAT))
	var north := (latitude - ORIGIN_LAT) * METERS_PER_DEGREE
	return Vector3(east, 0.0, -north)

func _build_road(road: Dictionary) -> void:
	var geometry: Array = road.get("geometry", [])
	if geometry.size() < 2:
		return
	var tags: Dictionary = road.get("tags", {})
	var highway := str(tags.get("highway", "residential"))
	var width := float(ROAD_WIDTHS.get(highway, 5.0))
	if tags.has("width"):
		var parsed_width := str(tags["width"]).replace("m", "").to_float()
		if parsed_width > 1.5 and parsed_width < 40.0:
			width = parsed_width
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(geometry.size() - 1):
		var a: Dictionary = geometry[i]
		var b: Dictionary = geometry[i + 1]
		var p1 := geo_to_local(float(a.get("lat", ORIGIN_LAT)), float(a.get("lon", ORIGIN_LON)))
		var p2 := geo_to_local(float(b.get("lat", ORIGIN_LAT)), float(b.get("lon", ORIGIN_LON)))
		var midpoint := (p1 + p2) * 0.5
		var origin_distance := Vector2(midpoint.x, midpoint.z).length_squared()
		if origin_distance < nearest_spawn_distance:
			nearest_spawn_distance = origin_distance
			spawn_position = midpoint
		var forward := Vector3(p2.x - p1.x, 0.0, p2.z - p1.z).normalized()
			spawn_yaw = atan2(-forward.x, -forward.z)
		var direction := Vector2(p2.x - p1.x, p2.z - p1.z)
		if direction.length_squared() < 0.01:
			continue
		var side := Vector3(-direction.y, 0.0, direction.x).normalized() * width * 0.5
		var base := vertices.size()
		vertices.append(p1 - side + Vector3(0, 0.035, 0))
		vertices.append(p1 + side + Vector3(0, 0.035, 0))
		vertices.append(p2 + side + Vector3(0, 0.035, 0))
		vertices.append(p2 - side + Vector3(0, 0.035, 0))
		indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	if vertices.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = road_material
	instance.name = "OSMRoad_%s" % str(road.get("id", road_count))
	add_child(instance)
	var road_body := StaticBody3D.new()
	road_body.name = "RoadCollision"
	var road_collision := CollisionShape3D.new()
	road_collision.shape = mesh.create_trimesh_shape()
	road_body.add_child(road_collision)
	add_child(road_body)
	road_count += 1

func _build_building(building: Dictionary) -> void:
	var geometry: Array = building.get("geometry", [])
	if geometry.size() < 4:
		return
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	var center := Vector3.ZERO
	var count := 0
	for point in geometry:
		var p := geo_to_local(float(point.get("lat", ORIGIN_LAT)), float(point.get("lon", ORIGIN_LON)))
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)
		center += p
		count += 1
	var footprint_x := maxf(3.0, max_x - min_x)
	var footprint_z := maxf(3.0, max_z - min_z)
	if footprint_x > 120.0 or footprint_z > 120.0:
		return
	center /= float(count)
	var tags: Dictionary = building.get("tags", {})
	var levels := clampi(str(tags.get("building:levels", "2")).to_int(), 1, 40)
	var height := clampf(str(tags.get("height", str(levels * 3.1))).replace("m", "").to_float(), 3.0, 140.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(footprint_x, height, footprint_z)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = center + Vector3(0, height * 0.5, 0)
	var material := StandardMaterial3D.new()
	var kind := str(tags.get("building", "yes"))
	if kind in ["industrial", "warehouse"]:
		material.albedo_color = Color(0.34, 0.37, 0.39)
	elif kind in ["commercial", "retail", "office"]:
		material.albedo_color = Color(0.48, 0.49, 0.47)
	else:
		material.albedo_color = Color(0.62, 0.57, 0.49)
	material.roughness = 0.88
	instance.material_override = material
	add_child(instance)
	_add_building_facade(center, footprint_x, footprint_z, height, material)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.position = instance.position
	body.add_child(collision)
	add_child(body)
	building_count += 1


func _add_building_facade(center: Vector3, width: float, depth: float, height: float, base_material: StandardMaterial3D) -> void:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.10, 0.19, 0.25)
	glass.metallic = 0.28
	glass.roughness = 0.22
	var lit_glass := StandardMaterial3D.new()
	lit_glass.albedo_color = Color(0.48, 0.39, 0.22)
	lit_glass.emission_enabled = true
	lit_glass.emission = Color(0.12, 0.075, 0.025)
	lit_glass.roughness = 0.3
	var floors := clampi(int(height / 3.0), 1, 35)
	var columns_x := clampi(int(width / 3.0), 1, 12)
	var columns_z := clampi(int(depth / 3.0), 1, 12)
	var window_w := minf(1.15, width / float(columns_x + 1) * 0.48)
	var window_h := minf(1.45, height / float(floors + 1) * 0.5)
	for floor_index in range(floors):
		var y := 1.4 + float(floor_index) * (height - 2.2) / float(maxi(1, floors))
		if y > height - 0.5:
			continue
		for column in range(columns_x):
			var x := -width * 0.5 + width * float(column + 1) / float(columns_x + 1)
			var mat := lit_glass if (floor_index + column + int(center.x)) % 7 == 0 else glass
			_add_window(center + Vector3(x, y, -depth * 0.5 - 0.012), Vector3(window_w, window_h, 0.035), mat)
			_add_window(center + Vector3(x, y, depth * 0.5 + 0.012), Vector3(window_w, window_h, 0.035), mat)
		for column in range(columns_z):
			var z := -depth * 0.5 + depth * float(column + 1) / float(columns_z + 1)
			var mat := lit_glass if (floor_index + column + int(center.z)) % 9 == 0 else glass
			_add_window(center + Vector3(-width * 0.5 - 0.012, y, z), Vector3(0.035, window_h, window_w), mat)
			_add_window(center + Vector3(width * 0.5 + 0.012, y, z), Vector3(0.035, window_h, window_w), mat)
	var roof_trim := MeshInstance3D.new()
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(width + 0.16, 0.16, depth + 0.16)
	roof_trim.mesh = trim_mesh
	roof_trim.position = center + Vector3(0, height + 0.05, 0)
	roof_trim.material_override = base_material
	add_child(roof_trim)

func _add_window(at: Vector3, dimensions: Vector3, mat: Material) -> void:
	var window := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	window.mesh = mesh
	window.position = at
	window.material_override = mat
	add_child(window)
