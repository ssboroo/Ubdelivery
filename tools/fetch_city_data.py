#!/usr/bin/env python3
"""Download real OSM road geometry and named delivery POIs for UBDELIVERY.

Source: OpenStreetMap / Overpass API. ODbL attribution is required.
This does not use, scrape, or export Google Maps data.
"""
from __future__ import annotations
import argparse
import json
import time
import urllib.parse
import urllib.request
from pathlib import Path

ENDPOINTS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]

def fetch(query: str) -> dict:
    body = urllib.parse.urlencode({"data": query}).encode()
    last_error = None
    for attempt in range(3):
        for endpoint in ENDPOINTS:
            try:
                req = urllib.request.Request(endpoint, data=body, headers={
                    "User-Agent": "UBDelivery/0.3 (OpenStreetMap game data importer)"
                })
                with urllib.request.urlopen(req, timeout=240) as response:
                    payload = json.loads(response.read().decode("utf-8"))
                    if not isinstance(payload, dict) or "elements" not in payload:
                        raise ValueError("Overpass returned an invalid JSON response")
                    return payload
            except Exception as exc:
                last_error = exc
                time.sleep(5 * (attempt + 1))
    raise RuntimeError(f"All Overpass retries failed: {last_error}")

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--south", type=float, default=47.87)
    ap.add_argument("--west", type=float, default=106.82)
    ap.add_argument("--north", type=float, default=47.97)
    ap.add_argument("--east", type=float, default=107.03)
    ap.add_argument("--output", default="data/ub_city_data.json")
    args = ap.parse_args()
    bbox = f"{args.south},{args.west},{args.north},{args.east}"
    query = f"""
    [out:json][timeout:220];
    (
      way["highway"]({bbox});
    );
    out geom;
    """
    road_payload = fetch(query)
    roads = []
    for item in road_payload.get("elements", []):
        tags = item.get("tags", {})
        geometry = item.get("geometry", [])
        if len(geometry) >= 2 and tags.get("highway") not in ("proposed", "construction"):
            roads.append({
                "id": item.get("id"),
                "name": tags.get("name") or tags.get("name:mn") or tags.get("name:en", ""),
                "highway": tags.get("highway", "residential"),
                "tags": tags,
                "geometry": geometry,
            })
    building_query = f"""
    [out:json][timeout:180];
    way["building"]({bbox});
    out geom;
    """
    building_payload = fetch(building_query)
    buildings = []
    for item in building_payload.get("elements", []):
        geometry = item.get("geometry", [])
        if len(geometry) >= 4:
            buildings.append({"id": item.get("id"), "tags": item.get("tags", {}), "geometry": geometry})

    poi_query = f"""
    [out:json][timeout:180];
    (
      nwr["amenity"]({bbox});
      nwr["shop"]({bbox});
      nwr["tourism"]({bbox});
      nwr["leisure"]({bbox});
      nwr["public_transport"]({bbox});
      nwr["office"]({bbox});
      nwr["healthcare"]({bbox});
      nwr["historic"]({bbox});
    );
    out center tags;
    """
    poi_payload = fetch(poi_query)
    places = []
    for item in poi_payload.get("elements", []):
        tags = item.get("tags", {})
        center = item.get("center", {})
        lat = item.get("lat", center.get("lat"))
        lon = item.get("lon", center.get("lon"))
        if lat is None or lon is None:
            continue
        name = tags.get("name") or tags.get("name:mn") or tags.get("name:en")
        if not name:
            continue
        category = next((tags[k] for k in (
            "amenity", "shop", "tourism", "leisure", "public_transport",
            "office", "healthcare", "historic"
        ) if tags.get(k)), "place")
        places.append({
            "osm_type": item.get("type"), "osm_id": item.get("id"),
            "name": name, "category": category,
            "lat": float(lat), "lon": float(lon), "tags": tags,
        })
    places.sort(key=lambda p: (p["category"], p["name"].casefold()))
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps({
        "source": "OpenStreetMap", "license": "ODbL-1.0",
        "attribution": "© OpenStreetMap contributors",
        "bbox": [args.south, args.west, args.north, args.east],
        "road_count": len(roads), "building_count": len(buildings), "place_count": len(places),
        "roads": roads, "buildings": buildings, "places": places,
    }, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"Saved {len(roads)} road ways and {len(places)} named places to {output}")
    print("Attribution required: © OpenStreetMap contributors")
    print("Coverage and accuracy depend on OpenStreetMap mapping.")

if __name__ == "__main__":
    main()
