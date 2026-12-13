# Real Ulaanbaatar map — Google Photorealistic 3D Tiles

This project uses Google Maps Platform Photorealistic 3D Tiles for the visible real-world city. It does not download Google map content into the repository.

## 1. Required Google Cloud setup

1. Open https://console.cloud.google.com/
2. Create/select a project and attach a billing account.
3. Enable **Map Tiles API**.
4. Create an API key.
5. Restrict the key to the **Map Tiles API** and set suitable API quotas/budget alerts.
6. Do not commit the key to GitHub or place it in a public build.

Google's official setup: https://developers.google.com/maps/documentation/tile/get-api-key

## 2. Install the Godot 3D Tiles renderer

Use Battle Road Labs' open-source Godot extension:

https://github.com/Battle-Road-Labs/3D-Tiles-For-Godot

Follow its current README and Releases page. This is a native GDExtension, not a GDScript-only addon. Install the release matching your Godot version and Windows x64 platform. Copy the plugin's `addons/cesium_godot` directory and its required native binary directory into this project, then enable **cesium_godot** under Project → Project Settings → Plugins.

The upstream README currently documents Windows as the supported platform for its release/build workflow. Verify the release's platform support before packaging for other operating systems.

## 3. Load Ulaanbaatar Google 3D Tiles

In the Godot editor:

1. Open the Cesium panel added by the plugin.
2. Create a new 3D scene / add a **CesiumGeoreference** node using the panel's supported workflow.
3. Set the georeference origin:
   - Latitude: `47.9184`
   - Longitude: `106.9177`
   - Height: `0`
   This is near Sukhbaatar Square and is the local game origin.
4. Add a blank 3D Tiles tileset.
5. Set its source to **From URL** and use:
   `https://tile.googleapis.com/v1/3dtiles/root.json?key=YOUR_RESTRICTED_API_KEY`
6. Enable **Show Credits On Screen**.
7. Add the plugin's dynamic camera or configure the game camera with the georeference and tileset references as described in the plugin's current documentation.
8. Run the scene while connected to the internet. The renderer streams visible Google tiles at runtime.

Google documents this root URL and renderer flow here:
https://developers.google.com/maps/documentation/tile/use-renderer

## 4. Local secret handling

Keep the API key outside Git. For example, store it in a local file ignored by Git, or enter it into the tileset URL in your local editor scene without committing that scene. Never publish a build containing an unrestricted key. A production game should use a key restricted to the required API and suitable application restrictions/quotas.

## 5. Real streets and destinations for gameplay

Photorealistic 3D Tiles are the visual 3D city; they are not a drivable road graph and do not supply a complete searchable POI database.

For independent gameplay routing and road/POI data, this project includes an OpenStreetMap Overpass importer:

```powershell
py tools/fetch_osm_ub.py
```

It creates `data/ub_osm_pois.json` with named amenities, shops, tourism, public transport, healthcare, leisure and other mapped features in a central Ulaanbaatar bounding box. Expand the bounding box with command-line options to cover more districts. This is community-mapped data and completeness varies; it is not literally every business or address.

OSM attribution must be displayed: **© OpenStreetMap contributors**. OSM data is ODbL-licensed; review the license before redistributing a substantial derived database:
https://www.openstreetmap.org/copyright

## 6. Important Google Maps Platform restrictions

- Display the Google Maps logo and the full dynamic data attribution supplied by the tiles renderer.
- Do not cover, crop out, or hide attribution.
- Do not scrape, bulk-download, cache beyond permitted rules, or store Google tiles, roads, Places results, addresses, or business names as an offline dataset.
- Do not trace roads/buildings from Google imagery to make a separate game map.
- Google Maps content is for the permitted in-app map visualization; use independently licensed data for the actual game road graph and gameplay logic.

Official policies:
https://developers.google.com/maps/documentation/tile/policies

## 7. Coverage and performance checks

Google says Photorealistic 3D Tiles imagery and maximum detail vary by region. Confirm Ulaanbaatar coverage in the running renderer before promising city-wide photogrammetry. If an area has no photorealistic coverage, use independently licensed map/3D assets there and label the data source appropriately.

Start with the central area around Sukhbaatar Square, then test Peace Avenue, Narnii Zam and the districts you want to include. Stream only the tiles around the active camera to manage memory and network use.
\n\n## What is and is not automated\n\nThe repository now contains a Windows installer script for the native Godot extension and the documented Google root URL/origin settings. The script cannot create or enable a Google Cloud project, attach billing, issue an API key, or accept Google's billing terms on your behalf. The Cesium tileset/georeference still needs to be created in the Godot editor using the plugin panel. No Google API key has been added to GitHub.\n