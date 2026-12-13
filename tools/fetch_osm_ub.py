#!/usr/bin/env python3
"""Fetch real Ulaanbaatar roads/buildings/POIs from OpenStreetMap.

This is deliberately separate from Google Maps: Google Maps Platform content must
not be scraped/exported into game data. OSM is ODbL-licensed and suitable for a
game-side geographic dataset when attribution and share-alike obligations are met.

Usage:
  py tools/fetch_osm_ub.py
  py tools/fetch_osm_ub.py --south 47.75 --west 106.70 --north 48.05 --east 107.15

The default bbox covers the central urban Ulaanbaatar play area, not every
administrative district of the capital.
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
    for endpoint in ENDPOINTS:
        try:
            req = urllib.request.Request(
                endpoint, data=body,
                headers={"User-Agent": "UBDelivery/0.1 (OpenStreetMap game data importer)"}
            )
            with urllib.request.urlopen(req, timeout=180) as response:
                return json.loads(response.read().decode("utf-8"))
        except Exception as exc:
            last_error = exc
            time.sleep(2)
    raise RuntimeError(f"All Overpass endpoints failed: {last_error}")

def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--south", type=float, default=47.75)
    ap.add_argument("--west", type=float, default=106.70)
    ap.add_argument("--north", type=float, default=48.05)
    ap.add_argument("--east", type=float, default=107.15)
    ap.add_argument("--output", default="data/ub_osm_pois.json")
    args = ap.parse_args()
    bbox = f"{args.south},{args.west},{args.north},{args.east}"
    query = f"""
    [out:json][timeout:150];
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
    payload = fetch(query)
    places = []
    for item in payload.get("elements", []):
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
            "osm_type": item.get("type"),
            "osm_id": item.get("id"),
            "name": name,
            "category": category,
            "lat": float(lat),
            "lon": float(lon),
            "tags": tags,
        })
    places.sort(key=lambda p: (p["category"], p["name"].casefold()))
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text(json.dumps({
        "source": "OpenStreetMap",
        "license": "ODbL-1.0",
        "attribution": "© OpenStreetMap contributors",
        "bbox": [args.south, args.west, args.north, args.east],
        "count": len(places),
        "places": places,
    }, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Saved {len(places)} named OSM places to {output}")
    print("Attribution required: © OpenStreetMap contributors")
    print("Coverage is limited to the selected bbox and OSM mapped features.")

if __name__ == "__main__":
    main()
