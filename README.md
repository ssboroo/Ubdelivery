# UBDELIVERY — Ulaanbaatar Real-World Driving Game

Godot 4.4+ 3D driving and delivery game using real, independently licensed OpenStreetMap road geometry and named places.

## Real city data — no Google Maps API required

The game builds its road surfaces from real OpenStreetMap road geometry. Named shops, amenities, public transport and landmarks become delivery destinations. The default data area covers central Ulaanbaatar (47.87–47.97 N, 106.82–107.03 E); it is not the entire capital and cannot guarantee every street or business is mapped.

### Prepare the real map data

Run from the repository root on Windows:

```powershell
py tools/fetch_city_data.py
```

It downloads:
- OSM road ways with their actual geographic geometry
- Named real OSM places for delivery destinations
- Road classes, names and mapped widths where available

It creates `data/ub_city_data.json`. Internet is required for this one-time download; the game reads the resulting local data and needs no Google API key.

Expand the area if needed:

```powershell
py tools/fetch_city_data.py --south 47.75 --west 106.70 --north 48.05 --east 107.15
```

Large bounding boxes can take several minutes and public Overpass services may rate-limit requests.

## Attribution and license

Data © OpenStreetMap contributors, available under the Open Database License (ODbL). Display attribution in-game and comply with ODbL: https://www.openstreetmap.org/copyright

The project does not scrape, export or convert Google Maps content.

## Current implementation in source

- Real-world coordinates projected into a local 3D city around Sukhbaatar Square.
- 3D road strips generated from OSM road polylines.
- Collision meshes generated for mapped roads and an extended ground collider.
- OSM building footprints converted into approximate 3D building volumes with collision.
- Named OSM places used as delivery targets.
- Vehicle spawn aligned with the nearest mapped road segment.
- Godot vehicle physics, Mongolian delivery HUD, pause toggle and persistent money/delivery save data.

## What is not yet "fully real"

The imported road geometry, building footprints and named places are real OSM data, but building volumes are simplified box approximations and the renderer is not photogrammetry. It does not yet include detailed architectural building meshes, real lane markings, traffic lights, a route-finding/navigation graph, live traffic, pedestrians or a validated traffic simulation. Road widths are inferred from OSM road classes when explicit width tags are absent. OSM coverage and accuracy vary. These systems need separate implementation and validation; the project does not claim they are finished.

## Requirements

- Godot 4.4+ (Forward+)
- Windows 10/11 x64
- Python 3.10+ for map data preparation

## Controls

- W / Up: accelerate
- S / Down: reverse / brake
- A,D / Left,Right: steer
- Space: handbrake
- E: complete delivery when close
- Esc: pause / resume
- Progress: saved locally after each successful delivery (`user://savegame.json`)
