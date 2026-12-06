# Google Login

Landgrab lets people sign in or register with "Continue with Google", alongside email and password. This uses [OmniAuth](https://github.com/omniauth/omniauth) via Devise.

How accounts are matched, linked and protected is explained in [ADR 0001](adr/0001-google-login-and-auth-identities.md). This page covers setting it up.

The button is hidden unless both `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` are set, so the feature is safe to deploy before the credentials exist.

## Create the Google OAuth client

You need a Google account that can create projects in the [Google Cloud Console](https://console.cloud.google.com/).

1. Open [APIs & Services → Credentials](https://console.cloud.google.com/apis/credentials) and choose (or create) a project for Landgrab.
2. If prompted, configure the **OAuth consent screen**:
   - Set the user type to **External**.
   - Set the app name and a support email.
   - Keep only the default scopes (`openid`, `email`, `profile`). These need no Google verification.
3. Choose **Create credentials → OAuth client ID**, with application type **Web application**.
4. Under **Authorised redirect URIs**, add the callback URL for every host that will use it (see below).
5. Copy the client ID and client secret.

### Redirect URIs

The callback path is always `/users/auth/google_oauth2/callback`. Google requires each redirect URI to match exactly (no wildcards), so add one per host:

| Where | Redirect URI |
| --- | --- |
| Local development | `http://localhost:3000/users/auth/google_oauth2/callback` |
| Production | `https://<production host>/users/auth/google_oauth2/callback` |
| A Heroku review app | `https://<review app host>/users/auth/google_oauth2/callback` |

Every Heroku review app has its own hostname, so Google login only works on a review app once that app's URL has been added by hand. Most of the time it is simplest to leave review apps without credentials; the button stays hidden there.

## Configure the app

Set these environment variables:

| Variable | Value |
| --- | --- |
| `GOOGLE_CLIENT_ID` | The OAuth client ID, ending `.apps.googleusercontent.com` |
| `GOOGLE_CLIENT_SECRET` | The OAuth client secret |

- **Locally:** uncomment them in your `.env` (see `.env.sample`).
- **Heroku:** `heroku config:set GOOGLE_CLIENT_ID=... GOOGLE_CLIENT_SECRET=... -a <app>`.

Treat the client secret like any other secret: don't commit it or paste it into chat, issues or pull requests.

## Troubleshooting

### The button doesn't appear

One or both variables are missing or blank. Restart the app after changing them.

### Google shows "Error 400: redirect_uri_mismatch"

The host you're using isn't in the client's **Authorised redirect URIs**, or the scheme or port differs (`http` versus `https`, `3000` versus another port). Copy the exact URI from the error message into the client's list.

### "Google didn't give us a verified email address"

Sign-in is refused when Google doesn't report the email as verified. There is no way around this by design; the person can use email and password instead.

### Someone signed up with Google and wants to use a different Google account

Signing in matches on the email, so a different Google account with a different email creates a separate user. Linking and unlinking are handled by support for now; the admin user page lists each user's auth identities.
