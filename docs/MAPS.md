# Maps

Landgrab's maps use [Leaflet](https://leafletjs.com/), with a [What3Words](https://what3words.com/) grid drawn on top when zoomed in. Every map shares the same set of **map layers** (the backgrounds people can switch between with the control at the bottom left), defined in `app/views/layouts/_leaflet_helpers.html.erb`.

| Layer | Needs | Notes |
| --- | --- | --- |
| Google | Nothing | Shown by default. Loaded from an unofficial tile URL rather than a licensed Google API, so it could stop working at any time. |
| OpenStreetMap | Nothing | Street map. |
| Esri Satellite | `ARCGIS_API_KEY` | Esri World Imagery satellite and aerial photography. Hidden when the key isn't set. |
| OS Road, OS Outdoor, OS Light | `OS_DATA_HUB_API_KEY` | Ordnance Survey maps of Great Britain (not imagery). Hidden when the key isn't set. |

The What3Words grid and tile data need `WHAT3WORDS_API_KEY`, which is required; see [SETUP.md](SETUP.md).

## Esri Satellite layer

The layer uses Esri's [World Imagery](https://www.arcgis.com/home/item.html?id=10df2279f9684e4a9f6a7f08febac2a9) map tile service through an ArcGIS Location Platform API key. Esri describes the imagery as 30 cm or better in parts of Western Europe and metropolitan areas, with lower resolution elsewhere. Check your own plots on the layer before relying on it.

Without `ARCGIS_API_KEY` set, the app works as before and simply doesn't offer the layer. Google stays the default layer either way.

### 1. Create an API key

Esri's own steps are in [Create an API key](https://developers.arcgis.com/documentation/security-and-authentication/api-key-authentication/tutorials/create-an-api-key/location-platform/). In short:

1. Sign up at [location.arcgis.com](https://location.arcgis.com), sign in, and click **My portal** in the dashboard.
2. Go to **Content > My content > New item**, choose **Developer credentials > API key credentials** and click **Next**.
3. For "Where will you use these credentials?", choose **Public application** (the key is visible in the page source, so it must never have private privileges).
4. For item access, choose **No item access**.
5. For privileges, select **Location services > Basemaps > Static basemap tiles** only. Esri's tutorial for combining World Imagery with other basemap layers uses this privilege.
6. Set an **expiration date** and **referrers** (see below), then give the credentials a title such as "Landgrab maps" and finish the wizard.
7. Choose **Generate the API key and go to item details page** and copy the key. **It is shown only once.** If you lose it, regenerate it from the credentials item page.

#### Referrers

The key is sent from the browser, so anyone can read it from the page source. Restricting referrers limits it to our domains, so a copied key is of little use elsewhere. Add every domain the site runs on (production, and the Heroku review app domains if you want the layer there). Esri says expiration and referrers can't be changed without invalidating the key, so decide on them before generating it. If you want the layer on `localhost` too, check what Esri's referrer field accepts, or use a separate key for local development.

#### Expiry and rotation

API keys last at most one year. Put a reminder in your calendar before the date, then follow Esri's [Rotate API keys](https://developers.arcgis.com/documentation/security-and-authentication/api-key-authentication/tutorials/) tutorial. When a key expires, the layer shows missing tiles but nothing else breaks.

### 2. Add the key to the app

Set `ARCGIS_API_KEY` to the key you copied.

**Local development.** Add it to your `.env` (copy `.env.sample` if you don't have one), then restart the server:

```sh
ARCGIS_API_KEY=your-key-here
```

**Heroku (production or staging).**

```sh
heroku config:set ARCGIS_API_KEY=your-key-here --app your-app-name
```

Heroku restarts the app, and the layer appears on the next page load.

**Review apps.** `app.json` lists `ARCGIS_API_KEY` as an optional variable. To have the layer on review apps, set it in the pipeline's review app config vars on Heroku, and include the review app domain in the key's referrers.

Check it worked by opening any map, clicking the layer control at the bottom left and choosing **Esri Satellite**.

### Attribution

Esri requires attribution to stay visible on the map whenever its imagery is shown. The layer displays "Powered by Esri | Esri, Vantor, Earthstar Geographics, and the GIS User Community", taken from the service's acknowledgments. Esri warns that these names can change, so recheck the [World Imagery item page](https://www.arcgis.com/home/item.html?id=10df2279f9684e4a9f6a7f08febac2a9) (Acknowledgments) now and then, and read [Esri and data attribution](https://developers.arcgis.com/documentation/esri-and-data-attribution/) before changing how the attribution is displayed.

### Cost

Esri's [pricing](https://location.arcgis.com/pricing/) lists basemap tiles at 2 million free per month, then $0.15 per 1,000. A map view loads a few dozen tiles, so check usage in your ArcGIS Location Platform dashboard after launch.

### Zoom

The layer is set to the same zoom limits as the others (native tiles to zoom 19, scaled up to 20). In some rural areas Esri may not have imagery that deep and show a "map data not yet available" tile. Lowering `maxNativeZoom` in `_leaflet_helpers.html.erb` avoids that at the cost of a blurrier image.

## Ordnance Survey layers

The OS layers use the [OS Maps API](https://docs.os.uk/os-apis/accessing-os-apis/os-maps-api) from the [OS Data Hub](https://osdatahub.os.uk). They are maps, not photography: **OS Road**, **OS Outdoor** (contours and paths, good for land projects) and **OS Light** (a muted style). OS also offers a Leisure style, which only comes in the British National Grid projection, so it isn't included.

Without `OS_DATA_HUB_API_KEY` set the three layers are left out. Google stays the default layer.

### Free data only, so zoom stops at 16

OS's free **OpenData plan** covers zoom levels 7 to 16. At zoom 17 and beyond OS serves paid MasterMap data, which the OpenData plan can't use. The layers therefore ask OS for tiles only up to zoom 16 and Leaflet scales those up when zooming further in, so the map gets blurry close up. Below zoom 7 the layers show nothing.

If sharper detail matters, OS's Premium plan includes up to £1,000 of premium data a month (about £0.033 per map view of 15 tiles beyond that), but it's meant for providers serving third parties, so check eligibility first. Raising `maxNativeZoom` in `_leaflet_helpers.html.erb` to 20 then switches the layers to premium detail, and the attribution wording changes to include a licence number. Don't do that on the free plan: the requests would fail.

### Coverage

Great Britain only. Northern Ireland and places abroad show no OS tiles.

### 1. Create an API key

Steps from OS's [getting started guide](https://docs.os.uk/os-apis/core-concepts/getting-started-with-an-api-project):

1. Sign up for the **OS OpenData Plan** at [osdatahub.os.uk](https://osdatahub.os.uk/plans) and log in.
2. Go to **Data > APIs > API Projects** and click **Create a new project**. Give it a name such as "Landgrab maps".
3. Click **Add an API to this project**, search for **OS Maps API**, add it and click **Done**.
4. The project page shows the **API key** (and a secret, which this app doesn't use). Copy the key.

OS recommend using a separate project for each environment so you can watch usage separately. To replace a leaked or old key, use **Actions > Regenerate API Key** on the project page; the old key stops working immediately.

### 2. Add the key to the app

Set `OS_DATA_HUB_API_KEY` the same ways as the Esri key above (`.env` locally, `heroku config:set OS_DATA_HUB_API_KEY=... --app your-app-name` on Heroku, and the review app config vars for review apps).

### Key security

The key sits in the tile URL, so anyone can read it from the page. I couldn't find any way to restrict an OS key to our domains. On the free plan that's low risk, since free OpenData is unlimited and OS only throttles projects to 600 transactions a minute. It becomes a cost risk if the project ever uses premium data.

### Attribution

The layers show "Contains OS data © Crown copyright and database right" followed by the current year, which is OS's wording for OpenData. This wording is only right while the layers stay on OpenData zoom levels.

## Troubleshooting

- **A layer isn't in the control.** `ARCGIS_API_KEY` (Esri) or `OS_DATA_HUB_API_KEY` (OS) isn't set in the running environment. Restart the app after changing `.env`.
- **An Esri layer is blank, or tiles return 401, 403 or a "Token Required" error.** Open your browser's network tab and look at a tile request. The usual causes are a key that has expired, a key without the **Static basemap tiles** privilege, or a page whose domain isn't in the key's referrers.
- **An OS layer is blank.** Look at a tile request in the network tab. A 401 or 403 means the key is wrong, or the project doesn't have the OS Maps API added. Tiles that fail only when zoomed in past 16 mean `maxNativeZoom` has been raised beyond what the free plan allows. The layer is also blank outside Great Britain and below zoom 7.
