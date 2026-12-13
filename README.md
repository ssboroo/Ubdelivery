# UBDELIVERY — Ulaanbaatar Real-World Driving Game

A Godot 4.4+ 3D arcade driving game set in Ulaanbaatar, Mongolia.

## Real-world map strategy

This project is designed to stream **Google Photorealistic 3D Tiles** inside Godot through the open-source **3D Tiles for Godot** GDExtension by Battle Road Labs. It can render real-world terrain, streets and photogrammetry where Google has coverage.

- Godot integration: https://github.com/Battle-Road-Labs/3D-Tiles-For-Godot
- Google Map Tiles API: https://developers.google.com/maps/documentation/tile/
- Google setup and billing: https://developers.google.com/maps/documentation/tile/get-api-key
- Google Map Tiles policies: https://developers.google.com/maps/documentation/tile/policies

**Important:** Google Maps content is streamed and displayed in the running app. Do not scrape, bulk-download, export, trace or convert Google map/imagery/Places content into offline game meshes or a separate database. Google Map Tiles requires an enabled billing account and a restricted API key. Follow Google's attribution and caching rules.

## Repository status

The Godot project foundation, vehicle controller, delivery loop, real-coordinate destination loader and setup guides are in this repository. The Google 3D Tiles GDExtension is a separate native dependency and must be installed for photorealistic Google scenery; it is not copied into this source repository. See [MAP_SETUP.md](MAP_SETUP.md).

## Requirements

- Godot 4.4 or newer (Forward+ renderer recommended)
- Windows 10/11 x64
- 3D Tiles for Godot GDExtension release matching your Godot version and platform
- Google Cloud project with Map Tiles API enabled, billing enabled, and a restricted API key

## Setup

1. Clone this repository.
2. Open `project.godot` in Godot.
3. Download the matching Windows x64 release of [3D Tiles for Godot](https://github.com/Battle-Road-Labs/3D-Tiles-For-Godot). Follow that release's instructions and copy its `godot3dtiles/addons/` and required `godot3dtiles/bin/` contents into this project's root, preserving the folder structure.
4. Enable **Project → Project Settings → Plugins → cesium_godot**.
5. In the Cesium panel, create a georeference and a blank 3D Tiles tileset. Set its source URL to:
   `https://tile.googleapis.com/v1/3dtiles/root.json?key=YOUR_RESTRICTED_GOOGLE_MAPS_API_KEY`
6. Enable **Show Credits On Screen** / attribution for the tileset. Do not hide the Google logo or provider credits.
7. Set the georeference origin near Sukhbaatar Square: latitude **47.9184**, longitude **106.9177**, height **0**.
8. Add the game scene's road vehicle and camera under the local game origin. Use the Google 3D scene as the streamed visual/geospatial environment.
9. Press F6/F5 to run.

Do not commit API keys. Keep credentials local and restrict the key to the Map Tiles API. Set daily quotas in Google Cloud to control spend.

## Game controls

- W / Up: accelerate
- S / Down: reverse / brake
- A,D / Left,Right: steer
- Space: handbrake
- E: accept/complete nearby delivery
- Esc: pause

## Real destination data (OpenStreetMap)\n\nGoogle 3D Tiles supply the visual city, not a route graph or complete POI database. To populate delivery missions with independently licensed real-world places, run:\n\n`py tools/fetch_osm_ub.py`\n\nThis creates `data/ub_osm_pois.json` for the central Ulaanbaatar bounding box. The importer uses OpenStreetMap / Overpass and displays real OSM destinations in the delivery mission system. Expand the bbox with `--south`, `--west`, `--north`, and `--east` to cover more districts. Data completeness depends on OpenStreetMap mapping. Display `© OpenStreetMap contributors` and follow the [ODbL license](https://www.openstreetmap.org/copyright).\n\n## Planned game systems

- Ulaanbaatar city driving with real-world geography
- Delivery and taxi jobs with destination selection
- Traffic, roadworks, snow/ice handling and bus-lane penalties
- Vehicle garage, upgrades, economy and progression
- Live destination lookup (only fetch details when needed; comply with Places API policies)

## Scope and data coverage

“Every place” cannot be guaranteed as a complete, static list: Google coverage varies by area, and Places results are returned according to the API's search and display rules. The game should search destinations on demand and let players choose from real returned places, rather than copying the entire Google Places database. Google 3D Tiles provide visual 3D coverage, not a guaranteed drivable road graph. Route/navigation gameplay requires a separately licensed route source and game-side road/traffic logic.

## Credits and licenses

- Godot Engine: MIT
- 3D Tiles for Godot: Apache-2.0 (separate dependency; retain its license and notices)
- Google Maps Platform: subject to Google Maps Platform terms, policies, billing and attribution requirements.
