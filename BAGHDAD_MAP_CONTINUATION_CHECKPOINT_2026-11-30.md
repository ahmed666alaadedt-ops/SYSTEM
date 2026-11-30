# Baghdad map and building continuation checkpoint
Date: 2026-11-30
Repository: ahmed666alaadedt-ops/SYSTEM
Working branch: `feature/world-map-streaming-continuation-20261130`

## Implemented on this branch
- Added `SYSTEM-WORLD/scripts/baghdad_ground_urban_district_manager.gd` and attached it to `ModernContinentManager`.
- Generated 16 ground-level infill buildings around the verified Republic Bridge corridor. Each has a building shell and collision, facade windows, balconies and rails, glazed ground-floor frontage, awning and Arabic/English sign, rooftop water tank, satellite dish, solar panels and facade air-conditioning units.
- Added two bank-side road corridors per riverbank with raised sidewalks, lane dashes and street lamps. Road elevation is sampled from the terrain instead of placing the road at world Y=0.
- Kept these 16 buildings explicitly marked as procedural game infill; they are not represented as surveyed OSM footprints.
- Extended `baghdad_osm_cell_streamer.gd` so real OSM building footprints receive batched facade windows, apartment balconies with rails and rooftop water tanks using one MultiMesh per detail type per 200 m cell, rather than creating one draw call per building detail. Mosque/church buildings retain their specialized worship architecture instead of receiving generic apartment facade treatment.
- Added regression coverage for the ground buildings, bridge and OSM apartment facade-detail batching, including balcony rails.
- Updated the OSM source workflow to install the generated metric cells into a temporary Godot project and run `validate_baghdad_osm_runtime.gd`.

## Verified results
- Canonical Godot workflow run: [46452907204](https://github.com/ahmed666alaadedt-ops/SYSTEM/actions/runs/46452907204)
  - Godot 4.3 import/parse: passed.
  - Baghdad tower landmarks/lobby: passed.
  - Baghdad ground buildings and Republic Bridge validator: passed.
  - Hunter guide/tunnel entry, continuous exam and tower operations: passed.
  - Latest canonical run [46454433011](https://github.com/ahmed666alaadedt-ops/SYSTEM/actions/runs/46454433011): Godot import, Baghdad tower landmarks, ground buildings/bridge, Hunter guide/tunnel, continuous exam all passed; tower operations was still running at last check. Do not claim the entire canonical workflow completed.
- Fresh OSM source/runtime workflow runs: [46453056036](https://github.com/ahmed666alaadedt-ops/SYSTEM/actions/runs/46453056036) and [46454225667](https://github.com/ahmed666alaadedt-ops/SYSTEM/actions/runs/46454225667) — **success**. The latest run also verified balcony rails.
  - OSM boundary relation 5638803 verified.
  - Republic Bridge ways 1077808833, 4080878, 754157537 and Tigris way 24709603 verified against the fresh snapshot.
  - Snapshot timestamp: `2026-11-29T23:14:37Z`.
  - Municipality bounds (WGS84): west 44.1846152, south 33.1797569, east 44.5699963, north 33.4868251.
  - Full municipal clip source counts include 41,697 buildings, 64,636 roads, 1,061 waterways, 852 bridges, 5,186 landuse features, 17,062 amenities, 970 railway features, 782 natural-water features and 188 entrances.
  - The runtime cell pack is deliberately a **core + Republic Bridge subset**, not the entire municipality: 200 m cells, bounds `[-2,20,-9,2]`, 276 occupied cells, 1,563 emitted building parts, 3,937 road parts, 215 bridge parts, 47 entrance points, pack size 537,154 bytes.
  - Godot OSM runtime test passed: center cell had 31 road meshes, 10 buildings, 15 landuse meshes and 10 building collisions; synthetic apartment facade regression produced 42 windows, 24 balconies, 24 balcony rails and one rooftop tank; Republic Bridge cell rendered both centerlines and the Tigris.
- OSM artifact: [SYSTEM-WORLD-Baghdad-OSM-boundary-candidate](https://github.com/ahmed666alaadedt-ops/SYSTEM/actions/runs/46453056036/artifacts/15394298970).

## Important remaining scope
- The municipal boundary and full OSM source were verified, but the installed runtime cell pack covers only the Baghdad core/bridge window. It does **not** yet provide full 861 km² citywide playable coverage.
- The 16 new ground buildings are procedural infill. The real OSM buildings in the metric cells use their source footprints, but this is not a complete cinematic rebuild of every building in Baghdad.
- No visual screenshot review or Android-device frame-rate/memory QA has been completed for this new building pass.
- Continue expanding real OSM cell coverage and building detail incrementally. Preserve the existing Baghdad towers, interiors, Republic Bridge/Tigris identity, and previous work. Power Tower remains a separate destination, not one of Baghdad's five towers.

## Change boundaries
- All work above is on `feature/world-map-streaming-continuation-20261130`.
- Do not merge this branch automatically.
- No changes were made to `main` by this continuation.
