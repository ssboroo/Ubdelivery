# Real Ulaanbaatar Map Setup (OpenStreetMap)

The active map implementation uses OpenStreetMap (OSM) road geometry and named places. Google Maps, Google Cloud billing, API keys and Cesium are **not required**.

## Windows setup

1. Install Python 3.10+ and Godot 4.4+.
2. Clone this repository and open a PowerShell terminal in the project root.
3. Download the city dataset:

```powershell
py tools/fetch_city_data.py
```

4. Wait for the importer to finish. It creates `data/ub_city_data.json`.
5. Open `project.godot` in Godot and press F6/F5.

The default bounding box covers central Ulaanbaatar. To request a larger area:

```powershell
py tools/fetch_city_data.py --south 47.75 --west 106.70 --north 48.05 --east 107.15
```

Larger downloads can be slow and public Overpass servers can rate-limit requests.

## What the game builds

- Road meshes from real OSM road polylines.
- Collision surfaces along those mapped roads.
- Delivery destinations from named OSM POIs.
- Local coordinates centered around Sukhbaatar Square.

## Data attribution

Show **© OpenStreetMap contributors** in the game and comply with ODbL: https://www.openstreetmap.org/copyright

## Limitations

OSM geometry is real geographic data, not photogrammetry. The current build does not yet include complete 3D buildings, a road-routing graph, lane-level navigation, live traffic, pedestrians or full traffic-light logic. OSM data completeness varies by district. These systems require additional development and testing.

## Optional legacy Google/Cesium experiment

The repository may contain earlier Cesium/Google setup helper files from an abandoned experiment. They are not part of the current map workflow and are not needed to run the OSM version. Do not run `tools/setup_windows.ps1` for the current workflow.
