# Maps

Landgrab's maps use [Leaflet](https://leafletjs.com/), with a [What3Words](https://what3words.com/) grid drawn on top when zoomed in. Every map shares the same set of **map layers** (the backgrounds people can switch between with the control at the bottom left), defined in `app/views/layouts/_leaflet_helpers.html.erb`.

| Layer | Needs | Notes |
| --- | --- | --- |
| Google | Nothing | Shown by default. Loaded from an unofficial tile URL rather than a licensed Google API, so it could stop working at any time. |
| OpenStreetMap | Nothing | Street map. |
| Esri Satellite | `ARCGIS_API_KEY` | Esri World Imagery satellite and aerial photography. Hidden when the key isn't set. |
| MapTiler Satellite | `MAPTILER_API_KEY` | MapTiler satellite and aerial imagery, without labels. Hidden when the key isn't set. |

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

## MapTiler Satellite layer

The layer uses [MapTiler Cloud](https://www.maptiler.com/cloud/)'s satellite map (`satellite-v4`, 256 px JPEG tiles), a mix of satellite and aerial imagery without labels. MapTiler rate the imagery at 5 to 50 cm per pixel across most of Western Europe, with aerial photography as recent as 2026. MapTiler don't publish how deep the imagery goes at every UK location, so check your own plots on the layer.

Without `MAPTILER_API_KEY` set, the layer is left out. Google stays the default layer either way.

### Which plan to use

MapTiler's [pricing](https://www.maptiler.com/cloud/pricing/) has two plans that matter here. **Use the plan that matches the instance.**

| | Free | Flex (commercial) |
| --- | --- | --- |
| Use | Non-commercial use only (plus research and development for commercial products, such as trying it on a staging site) | Commercial use |
| Price | $0 | $30/month |
| Included | 100k API requests and 5k sessions a month | 500k API requests and 25k sessions a month |
| Beyond that | The service pauses until next month | $0.15 per 1,000 requests, billed automatically |
| API keys | 1 | Many (1,000) |
| MapTiler logo on the map | Required | Not required |

- **Non-commercial instances:** create a free account and use a free-plan key. The layer shows the MapTiler logo, as the free plan requires.
- **Commercial instances:** use the Flex plan (or a custom plan from MapTiler sales for high volumes). The free plan's terms don't allow commercial use, so don't put a free-plan key on a commercial instance.

Plain Leaflet tiles are billed by **request**, one per 256 px tile, not by session (sessions only apply to MapTiler's own SDK and Leaflet plugin). A map view loads roughly 30 tiles, so Flex's 500k requests cover about 16,000 map views a month.

### 1. Create an API key

From MapTiler's [API key docs](https://docs.maptiler.com/guides/developer/credentials/api-key/):

1. Create an account at [cloud.maptiler.com](https://cloud.maptiler.com) (choose the free or paid plan as above) and go to the **API keys** page.
2. Click **New key**, or **Edit** next to an existing key.
3. Under **Allowed HTTP origins**, add each domain the instance runs on, for example `*.example.com`. This is the main protection: the key is visible in the page source, but a key restricted to our domains is of little use elsewhere.
4. Save and copy the key.

MapTiler recommend a separate key per environment. A free account only has one key, so on free-plan instances restrict it to that instance's domain. Don't add `localhost` to a production key: MapTiler note that allowing localhost "isn't real security". Use a separate key for local development.

### 2. Add the key to the app

Set `MAPTILER_API_KEY` the same ways as the Esri key above: `.env` locally, `heroku config:set MAPTILER_API_KEY=your-key-here --app your-app-name` on Heroku, and the review app config vars for review apps (with the review app domain allowed on the key).

### Attribution and logo

The layer shows "© MapTiler" linking to MapTiler's [copyright page](https://www.maptiler.com/copyright/), which lists the satellite data sources (including Maxar, NASA and Copernicus). MapTiler require this to stay visible and readable. The MapTiler logo is also shown, in the bottom-right, while the layer is active. Only the free plan requires it, but it's shown on every plan so there's one code path.

The layer has no labels, so it doesn't need the "© OpenStreetMap contributors" credit that MapTiler's labelled maps do.

### Zoom

The layer uses the same zoom limits as the others (native tiles to zoom 19, scaled up to 20). MapTiler's satellite tileset goes to zoom 22 in places, so `maxNativeZoom` in `_leaflet_helpers.html.erb` can be raised if the imagery stays sharp at your plots.

## Troubleshooting

- **The layer isn't in the control.** `ARCGIS_API_KEY` (Esri) or `MAPTILER_API_KEY` (MapTiler) isn't set in the running environment. Restart the app after changing `.env`.
- **The Esri layer is blank, or tiles return 401, 403 or a "Token Required" error.** Open your browser's network tab and look at a tile request. The usual causes are a key that has expired, a key without the **Static basemap tiles** privilege, or a page whose domain isn't in the key's referrers.
- **The MapTiler layer is blank, or tiles return 403.** Look at a tile request in the network tab. The usual causes are a page whose domain isn't in the key's Allowed HTTP origins, a key that's been regenerated or deleted, or the free plan's monthly limits having paused the service.
