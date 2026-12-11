# SETUP

You'll need [Docker](https://www.docker.com/) installed.

Checkout this repo and navigate to the directory.

Create an `.env` file to hold required environment variables.

```sh
cp .env.sample .env
```

Build the services via docker;

```sh
docker compose build
```

Run the server...

```sh
docker compose up
```

Open the site at [localhost:3000](http://localhost:3000)!

Register in the UI, then set yourself (the first user) as admin;

```sh
docker compose exec app bin/rails runner 'User.first.update!(admin: true)'
```

Access the Rails console (for any other changes);

```sh
docker compose exec app bin/rails c
```

## Optional: Google and LinkedIn login

To enable "Continue with Google", create a Google OAuth client and set `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`; see [GOOGLE_LOGIN.md](GOOGLE_LOGIN.md). For "Continue with LinkedIn", create a LinkedIn app and set `LINKEDIN_CLIENT_ID` and `LINKEDIN_CLIENT_SECRET`; see [LINKEDIN_LOGIN.md](LINKEDIN_LOGIN.md).

## Emails

Set the sender address and the business details shown in email footers. See [EMAILS.md](EMAILS.md).

## Background jobs

Emails and other slow work run as background jobs, processed by [Solid Queue](https://github.com/rails/solid_queue). In production, Solid Queue runs inside the web (Puma) process by default, so there is nothing to set up and no extra dyno to pay for.

If you'd rather run a separate worker, set `SOLID_QUEUE_IN_PUMA=false` and scale up the `jobs` process from the `Procfile` (for example `heroku ps:scale jobs=1`). Don't run both.

Locally, run `bin/jobs` alongside the server, or set `SOLID_QUEUE_IN_PUMA=true` to run jobs inside Puma.

If emails aren't being sent, check that one of these is running. Without a worker, jobs wait in the queue and are all processed as soon as one starts.

## Optional: Esri satellite map layer

Maps use Leaflet with What3Words, and can offer Esri satellite imagery as an extra layer. See [MAPS.md](MAPS.md) for the API keys and setup.

## Troubleshooting

### Crash when trying to view plots

Check that RGeo is configured with Geos;

```sh
RGeo::Geos.supported?
```

and if not, see [these instructions](https://github.com/rgeo/rgeo/blob/main/doc/Enable-GEOS-and-Proj4-on-Heroku.md).

### Database filling up (> 8,000 rows with no records);

```sh
heroku pg:psql
SELECT COUNT(srid) FROM spatial_ref_sys WHERE srid <> 4326;
DELETE FROM spatial_ref_sys WHERE srid <> 4326;
```

### Error when starting the container: "A server is already running."

```sh
docker compose run app rm /usr/app/landgrab/tmp/pids/server.pid
```

### Could not find xxx in locally installed gems

```sh
docker compose exec app bin/bundle install
```
