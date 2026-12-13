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
var spawn_position := Vector3.ZERO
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
	print("Built %d real OSM road ways." % road_count)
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
