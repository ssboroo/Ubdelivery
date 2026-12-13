extends Node
class_name OSMPlaces

const ORIGIN_LAT := 47.9184
const ORIGIN_LON := 106.9177
const METERS_PER_DEGREE := 111320.0

var places: Array[Dictionary] = []

func _ready() -> void:
    load_places()

func load_places() -> void:
    places.clear()
    var path := "res://data/ub_city_data.json"
    if not FileAccess.file_exists(path):
        push_warning("No OSM POI data. Run: py tools/fetch_osm_ub.py")
        return
    var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
    if typeof(parsed) != TYPE_DICTIONARY:
        push_warning("OSM POI JSON is invalid.")
        return
    for row in parsed.get("places", []):
        if typeof(row) == TYPE_DICTIONARY and row.has("lat") and row.has("lon"):
            places.append(row)
    print("Loaded %d real OSM destinations." % places.size())

func geo_to_local(latitude: float, longitude: float) -> Vector3:
    var east := (longitude - ORIGIN_LON) * METERS_PER_DEGREE * cos(deg_to_rad(ORIGIN_LAT))
    var north := (latitude - ORIGIN_LAT) * METERS_PER_DEGREE
    return Vector3(east, 0.2, -north)

func random_destination() -> Dictionary:
    if places.is_empty():
        return {}
    return places[randi() % places.size()]

func destination_position(place: Dictionary) -> Vector3:
    return geo_to_local(float(place.get("lat", ORIGIN_LAT)), float(place.get("lon", ORIGIN_LON)))
