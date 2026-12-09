# Maps

Landgrab's maps use [Leaflet](https://leafletjs.com/), with a [What3Words](https://what3words.com/) grid drawn on top when zoomed in. Every map shares the same set of **map layers** (the backgrounds people can switch between with the control at the bottom left), defined in `app/views/layouts/_leaflet_helpers.html.erb`.

| Layer | Needs | Notes |
| --- | --- | --- |
| Google | Nothing | Shown by default. Loaded from an unofficial tile URL rather than a licensed Google API, so it could stop working at any time. |
| OpenStreetMap | Nothing | Street map. |
| Esri Satellite | `ARCGIS_API_KEY` | Esri World Imagery satellite and aerial photography. Hidden when the key isn't set. |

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

## Troubleshooting

- **The layer isn't in the control.** `ARCGIS_API_KEY` isn't set in the running environment. Restart the app after changing `.env`.
- **The layer is blank, or tiles return 401, 403 or a "Token Required" error.** Open your browser's network tab and look at a tile request. The usual causes are a key that has expired, a key without the **Static basemap tiles** privilege, or a page whose domain isn't in the key's referrers.
