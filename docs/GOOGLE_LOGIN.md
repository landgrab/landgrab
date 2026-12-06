# Google Login

Landgrab lets people sign in or register with "Continue with Google", alongside email and password. This uses [OmniAuth](https://github.com/omniauth/omniauth) via Devise.

The button is hidden unless both `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` are set, so the feature is safe to deploy before the credentials exist.

## How it works

Each Google sign-in is stored as an **auth identity**: a provider plus the provider's user id. A user can have one per provider. Google and [LinkedIn](LINKEDIN_LOGIN.md) are supported, and nothing in the model is specific to either. Password login is unchanged.

### Signing in

When someone chooses "Continue with Google", the app first looks for an auth identity matching Google's user id.

- **Found:** that user is signed in, whatever email Google now reports. Changing the email on either side doesn't break the link.
- **Not found:** the app looks at the email Google reports, which must be marked verified. Without a verified email, sign-in is refused.
  - If a user already has that email (compared case-insensitively), the Google sign-in is linked to them. See [Linking and passwords](#linking-and-passwords).
  - Otherwise a new user is created.

Cancelling at Google, a Google error, or a missing verified email all return to the sign-in page with a `danger:` flash.

### New users

A user created through Google gets their email and name from Google. The name is filled in once, at sign-up, and never overwritten afterwards. They are given a random password they don't know, so "Forgot password" works as a way to add a real one.

Google sign-up behaves like email sign-up in other respects: the referral token survives the round trip to Google, a gift redemption link returns to the right page after sign-in, and an admin can sign in with Google like anyone else.

### Linking and passwords

A person with an existing email-and-password user links Google by signing out and choosing "Continue with Google" with the same email address. There is no way to link while signed in.

Password sign-up doesn't check that someone owns the email they register with, so an existing password can't be trusted. When Google links to an existing user, that user's password is replaced with a random one and their remember-me sessions are ended. The person who owns the Google account is the only one who can get in, and they can set a new password with "Forgot password". Anyone who knew the old password is locked out.

A Google account whose email differs from every user's email creates a separate user; accounts are never merged automatically. Someone with two emails can therefore end up with two users, and needs to contact support.

### Managing auth identities

The profile settings page lists the signed-in user's auth identities, and the admin user page lists any user's. Unlinking is done by support.

## Set up

### Create the Google OAuth client

You need a Google account that can create projects in the [Google Cloud Console](https://console.cloud.google.com/).

1. Open [APIs & Services → Credentials](https://console.cloud.google.com/apis/credentials) and choose (or create) a project for Landgrab.
2. If prompted, configure the **OAuth consent screen**:
   - Set the user type to **External**.
   - Set the app name and a support email.
   - Keep only the default scopes (`openid`, `email`, `profile`). These need no Google verification.
3. Choose **Create credentials → OAuth client ID**, with application type **Web application**.
4. Under **Authorised redirect URIs**, add the callback URL for every host that will use it (see below).
5. Copy the client ID and client secret.

#### Redirect URIs

The callback path is always `/users/auth/google_oauth2/callback`. Google requires each redirect URI to match exactly (no wildcards), so add one per host:

| Where | Redirect URI |
| --- | --- |
| Local development | `http://localhost:3000/users/auth/google_oauth2/callback` |
| Production | `https://<production host>/users/auth/google_oauth2/callback` |
| A Heroku review app | `https://<review app host>/users/auth/google_oauth2/callback` |

Every Heroku review app has its own hostname, so Google login only works on a review app once that app's URL has been added by hand. Most of the time it is simplest to leave review apps without credentials; the button stays hidden there.

### Configure the app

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

Sign-in is refused when Google doesn't report the email as verified. The person can use email and password instead.

### Someone signed up with Google and wants to use a different Google account

Signing in matches on the email, so a different Google account with a different email creates a separate user. Linking and unlinking are handled by support for now; the admin user page lists each user's auth identities.
