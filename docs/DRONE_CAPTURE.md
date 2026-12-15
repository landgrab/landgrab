# Drone capture

How to survey a site with our DJI Mavic 3 Enterprise (with the RTK module), turn the photos into map tiles, and serve them in Leaflet.

> **Status:** this document covers capturing and processing imagery. The app doesn't yet have a layer for it: [MAPS.md](MAPS.md) lists the layers that exist today. [Serving the tiles in Leaflet](#4-serving-the-tiles-in-leaflet) describes what adding one involves.

Menu names below are from DJI Pilot 2 and may differ slightly between app and firmware versions. Where the details matter, check DJI's own manual for the Mavic 3 Enterprise series.

## The pipeline

```
Plot boundary (KML)  ->  Mapping mission  ->  Fly  ->  Photos (JPEG, geotagged)
                                                              |
Static tiles on object storage  <-  gdal2tiles  <-  Orthomosaic (GeoTIFF)  <-  WebODM
```

A **drone survey** (one orthomosaic of a plot on one date) is the output. Everything up to the GeoTIFF happens on your computer, not in the Rails app.

## 1. Before you fly

### Legal and safety

Check the rules for where you operate (in the UK, the CAA's Drone Code: operator ID, flyer ID and the right category for the drone's class mark). Get the landowner's permission, check airspace and NOTAMs, and look for people, livestock, overhead lines and tall trees on or near the site. This document doesn't replace any of that.

### Equipment

- Mavic 3 Enterprise with the RTK module fitted, and the DJI RC Pro Enterprise (or compatible controller) running **DJI Pilot 2**.
- At least 3 charged batteries. Mapping a large site takes several flights.
- A microSD card with plenty of space. A big survey is many gigabytes of JPEGs.
- A positioning source for centimetre accuracy. Either a mobile network RTK (NTRIP) service, or a base station such as the DJI D-RTK 2. Without one the drone falls back to ordinary GPS, which is typically metres out.
- Optional: ground control points (GCPs, see [Accuracy](#accuracy-gcps-and-check-points)).

### Get the site boundary

Draw the area to fly as a polygon and export it as KML:

- Easiest: draw it in Google Earth or [geojson.io](https://geojson.io) and export KML.
- Or take the plot polygons from the `plots` table (PostGIS) and export them with `ogr2ogr`.

Make the polygon **slightly larger than the plots** (about 10 m of margin). Edge pixels are the least reliable in an orthomosaic, and the margin means the plots sit in the good part of the map.

Copy the KML to the controller (USB or the controller's storage) so Pilot 2 can import it.

> **Easiest:** on the admin plot page, click **Download flight area (KML)**. It gives you the plot polygon plus a 10 m margin, so you don't need to draw it by hand. The drone can't take a pasted script: Pilot 2 imports files, and it works out the actual flight path itself from the polygon and the settings below.

## 2. Plan the mission

In DJI Pilot 2, create a new **Mapping** (area route) mission rather than a hand-placed waypoint route. It generates the lawnmower pattern for you from a polygon, which is what orthomosaic processing needs. Plain waypoint missions suit inspecting one object, not covering an area.

1. In Pilot 2 choose **Create Route** and the area/mapping type, then import your KML, or draw the polygon on the map.
2. Set the parameters below.
3. Save the route with a clear name (`<site>-<yyyy-mm>`) so you can repeat the same flight later.

### Recommended settings

Start with these and adjust for the site.

| Setting | Suggested value | Why |
| --- | --- | --- |
| Altitude | 60-100 m above takeoff | Lower gives sharper imagery but more photos and flights; see the table below. |
| Front overlap | 80% | Overlap is what lets the software match photos. Raise it over trees, grass or water. |
| Side overlap | 70% | As above. |
| Camera | Wide camera | The Mavic 3 Enterprise's wide camera has a mechanical shutter, which avoids the distortion a rolling shutter causes when mapping. |
| Photo format | JPEG | Enough for WebODM, and much smaller than RAW. |
| Gimbal | Straight down (nadir) | Standard for orthomosaics. |
| Speed | Whatever Pilot 2 calculates from the shutter interval | Don't force it higher or you'll get blur or gaps. |
| Terrain follow | On, if the site is hilly | Holds a constant height above the ground so overlap and resolution stay even. Needs a terrain (DSM) file imported. |
| Main flight direction | Along the longest side of the site | Fewer turns, so shorter flights. |
| RTK | On, with your base station or NTRIP | Gives accurate positions in every photo. |

Roughly, the wide camera gives these results (check Pilot 2's own estimate before flying):

| Altitude | Ground resolution (per pixel) | Coverage per flight |
| --- | --- | --- |
| 60 m | ~1.6 cm | Smaller area, many more photos |
| 100 m | ~2.7 cm | Good balance for most sites |
| 120 m | ~3.3 cm | Largest area per battery, the legal limit in many places |

Pick the altitude from the finest detail you need. If people only need to find their tile and see the habitat, 100 m is plenty. Higher resolution multiplies photos, flight time and tile storage.

### Trees and obstacles

A Mapping mission flies a fixed pattern at a set height. It doesn't plan a route around trees, so **you** avoid them by planning:

- Do a walk or a low manual flight first and note the **tallest tree, pole or wire** on or near the site. Set the mission altitude at least 20-30 m above it. If that is too high for the resolution you want, split the site into separate missions at different heights.
- The Mavic 3 Enterprise has obstacle sensing in all directions, and you can set it to brake or bypass. Treat it as a last line of defence: it can miss thin branches, wires, bare winter twigs and anything in poor light, and it works less well at higher speeds. Check what Pilot 2 does in mapping missions in the current manual rather than assuming.
- **Terrain follow** keeps a constant height above the model you give it. If that model is a bare-ground one, the drone will descend towards the tree tops on wooded slopes. Use a surface model that includes the trees, or leave terrain follow off and fly at a safe fixed height.
- Set the return-to-home height above the tallest object too.
- Keep the drone in sight, hold the controller ready to pause or take over, and stay clear of the tree line on the first pass.

### Light and weather

- Fly in **even light**: bright overcast is best, or within a couple of hours of solar noon in clear weather. Long shadows and moving cloud shadows show up as patches in the finished map.
- Avoid strong wind (the route and battery estimate assume steady flight) and rain.
- Avoid flying with the sun low or after heavy rain on bare soil, when the ground looks very different from one pass to the next.
- Fly the **whole site in one session** so the lighting matches across flights.

## 3. Fly and process

### Flying

1. Set up the base station (or connect NTRIP) and wait for **RTK FIX** in Pilot 2. Don't fly the mission until it shows a fixed solution.
2. Load the saved route, run the pre-flight checks and start it.
3. The drone flies the pattern, takes the photos and can return home when the battery runs low. If a mission needs several batteries, Pilot 2 can resume it from where it stopped.
4. After landing, copy the photos off the card (they carry the RTK position in their EXIF data) and **back them up** before formatting anything.

### Accuracy, GCPs and check points

RTK makes photo positions accurate, but a few **ground control points** or **check points** tie the map to the ground and prove how good it is. Place 5 or more markers spread across the site (including the corners and middle), and record each one's position with a survey-grade GNSS receiver. Mark them in WebODM's GCP editor, and keep some back as check points that you measure the result against.

If you can't do this, the map will still line up with itself, but expect it to sit slightly off the What3Words grid. The grid is the thing people compare it to, so check for that (see [Checking the result](#checking-the-result)).

### Processing

[WebODM](https://webodm.net/) is open source (the Docker version runs on your own computer) and produces an orthomosaic from the photos.

1. Create a project and upload all the photos (and the GCP file if you have one).
2. Use an **orthophoto** preset suited to the area. High-resolution presets need a lot of RAM; if it fails, use a lower quality preset or process in chunks.
3. Download the **orthophoto** (`odm_orthophoto.tif`). That GeoTIFF is the survey.

### How the photos become tiles

The location in each photo's EXIF data is only a starting point, and there's no direct conversion from one photo to a tile. Three steps do the work:

1. **WebODM** uses each photo's position (very accurate with RTK) to know which photos overlap, then matches features between them to work out the camera positions and a 3D model of the ground. It then projects every photo flat onto that surface (orthorectification) and blends them into one large image, an orthomosaic. The GeoTIFF is georeferenced, so each pixel has a real-world coordinate, normally in a local projection such as UTM.
2. **`gdalwarp`** reprojects it into Web Mercator (EPSG:3857), the projection Leaflet's tile grid uses.
3. **`gdal2tiles`** slices it along that grid. At zoom `z` the world is split into 2^z by 2^z squares, so a position gives a tile number (`x`, `y`) with a fixed formula, and each pixel lands in exactly one tile. It writes a 256 px image for each square the survey touches, at every zoom from the finest down, shrinking the image for each coarser level.

Leaflet then asks for `{z}/{x}/{y}` for whatever the map is showing, which is why the files only need to sit at the right path on a web server.

### Making tiles

Convert the GeoTIFF to a pyramid of `z/x/y.png` (or `.jpg`) tiles with `gdal2tiles`, from [GDAL](https://gdal.org/):

```sh
# Reproject to web mercator so tiles line up with Leaflet's grid
gdalwarp -t_srs EPSG:3857 -r bilinear -dstalpha odm_orthophoto.tif survey-3857.tif

# Cut into XYZ tiles. --xyz matches Leaflet's default numbering (see below).
gdal2tiles.py --xyz --zoom=14-21 --processes=4 --webviewer=none survey-3857.tif tiles/
```

Notes:

- **Zoom range.** Each zoom level has four times as many tiles as the one before, so it's cheap to keep the low levels and costly to add the top ones. At UK latitudes a 2.7 cm/pixel survey supports about zoom 21 and a 1.6 cm one about zoom 22. Don't go past the resolution you actually captured, as it only makes bigger, blurrier tiles.
- **`--xyz`** flips the row numbering to the one Leaflet (and OSM, Google and Esri) use. Without it `gdal2tiles` writes TMS numbering, and the map shows tiles in the wrong place or not at all unless you set `tms: true` in Leaflet.
- **Format.** PNG keeps transparency for the area outside the survey, so the base layer shows through, but the files are large. For big sites consider JPEG tiles, which are much smaller but opaque, with `--tiledriver=JPEG`, or WebP if your GDAL version supports it.
- **Check the size.** A multi-hectare survey to zoom 21 can run to tens of thousands of files.

### Checking the result

Open the tiles in a quick local Leaflet page, or in QGIS, and compare against the existing satellite layers:

- Do roads, field boundaries and buildings line up with the Esri layer to within a few metres?
- Does the What3Words grid sit on the features you'd expect?
- Are there blurry patches, ghosting on trees or water, or visible seams between flights?

## 4. Serving the tiles in Leaflet

Upload the `tiles/` folder to an object store (S3, Cloudflare R2 or similar) with public read access, ideally behind a CDN, and set long cache headers. Then Leaflet reads it like any other tile layer:

```js
const survey = L.tileLayer('https://<bucket-or-cdn>/<site>/<yyyy-mm>/{z}/{x}/{y}.png', {
  attribution: 'Drone survey, <date>',
  minZoom: 14,
  maxNativeZoom: 21, // the highest zoom you generated
  maxZoom: 22,       // lets people zoom a little further, scaling the last level up
  bounds: [[south, west], [north, east]], // stops requests for tiles outside the survey
  errorTileUrl: ''   // tiles missing at the edges just stay blank
});
```

Adding it to the app means putting it in the shared layer list in `app/views/layouts/_leaflet_helpers.html.erb`, alongside the layers described in [MAPS.md](MAPS.md). Things still to decide when doing that:

Decided so far:

- A drone survey belongs to a **plot**, because a project's plots can be far apart. A plot can have many, dated, so history is kept.
- It is a map layer that is the default wherever a drone survey covers the view, falling back to the existing layers elsewhere. The existing Google layer is left alone.
- Tiles are pre-generated and registered by hand (URL template, bounds, zoom range, capture date) rather than uploaded and processed by the app.

## Tile videos

Separately from surveys, the admin plot page can export a **tile video route**: a drone filming a short zoom-out clip of each tile in turn. It is under **Drone** at the bottom of the page. Choose all tiles or only those with a usable subscription, then **Download tile video route (ZIP)**.

The ZIP holds:

- `part-N-of-M.kmz`: a DJI waypoint route per part, for the Mavic 3 Enterprise in DJI Pilot 2 (import it from the route list). A part covers at most 100 tiles, about one battery, and each part starts and ends at the takeoff point. Fly them in order.
- `manifest.csv`: every clip in the order it is filmed, with its tile's What3Words address, centre coordinates, direction and whether to reverse it.

How the route works:

- Tiles are visited in rows from the north-west corner: west to east, then east to west on each row going south.
- At each tile the drone looks straight down and moves vertically between 2 m and 20 m above the takeoff point at 2 m/s, recording as it goes.
- It films in whichever direction matches its height, to save battery. It arrives high and films a descent, arrives low and films a climb. **Reverse the clips marked `reverse` in the manifest** so every clip zooms out.
- Between tiles it flies low (2 m) when the next tile is 15 m away or less, and otherwise climbs and crosses at 20 m. Return-to-home height is 20 m.
- Each video file's name ends with the tile's What3Words address (`filled.count.soap`).
- Heights are measured from the takeoff point and the route knows nothing about the ground, so **take off on the plot, only use it on near-flat land, and check that the ground, trees and anything between tiles are clear at 2 m**.

The route files follow DJI's [WPML format](https://developer.dji.com/doc/cloud-api-tutorial/en/api-reference/dji-wpml/overview.html), which is written from the documentation and has not yet been confirmed against a Pilot 2 import. If Pilot 2 rejects a file, export a one-waypoint route from Pilot 2 and compare its structure.

## Repeating a survey

Flying the same saved route each season gives comparable imagery and lets people watch the land change. Keep:

- The saved route (and the exported KML) in version control or shared storage.
- The original photos and the GeoTIFF for each survey, since tiles can always be rebuilt from them but not the other way round.
- A short note per survey: date, weather, altitude, RTK source, whether GCPs were used.
