# LinkedIn Login

Landgrab lets people sign in or register with "Continue with LinkedIn", alongside email and password and [Google](GOOGLE_LOGIN.md). This uses [OmniAuth](https://github.com/omniauth/omniauth) via Devise, with LinkedIn's "Sign In with LinkedIn using OpenID Connect" product.

The button is hidden unless both `LINKEDIN_CLIENT_ID` and `LINKEDIN_CLIENT_SECRET` are set, so the feature is safe to deploy before the credentials exist.

## How it works

LinkedIn works exactly like Google, and shares its code: each LinkedIn sign-in is stored as an **auth identity** (a provider plus LinkedIn's user id), and the same rules decide who gets signed in. Read [GOOGLE_LOGIN.md](GOOGLE_LOGIN.md) for the detail; in short:

- An auth identity matching LinkedIn's user id signs its user in, whatever email LinkedIn now reports.
- Otherwise LinkedIn must report a **verified** email. Without one, sign-in is refused.
  - If a user already has that email (compared case-insensitively), LinkedIn is linked to them, and their password is replaced with a random one because password sign-up never proved they own the email. They can set a new one with "Forgot password".
  - Otherwise a new user is created, with their name and email taken from LinkedIn once, at sign-up.
- A user can have one auth identity per provider. Someone who signs in with Google and later with LinkedIn, using the same verified email, ends up as one user with two auth identities. Different emails create separate users, and accounts are never merged automatically.
- There is no way to link while signed in, and unlinking is done by support.

Cancelling at LinkedIn, a LinkedIn error, or a missing verified email all return to the sign-in page with a `danger:` flash.

## Set up

### Create the LinkedIn app

You need a LinkedIn account, and a [LinkedIn Page](https://www.linkedin.com/help/linkedin/answer/a543852) for the organisation to associate the app with.

1. Open the [LinkedIn Developer Portal](https://www.linkedin.com/developers/apps) and choose **Create app**.
2. Set the app name and logo, choose the organisation's LinkedIn Page, and accept the terms.
3. On the **Products** tab, request **Sign In with LinkedIn using OpenID Connect**. It is approved straight away and grants the `openid`, `profile` and `email` scopes the app asks for.
4. On the **Auth** tab, copy the **Client ID** and **Primary Client Secret**.
5. Still on the **Auth** tab, under **Authorized redirect URLs for your app**, add the callback URL for every host that will use it (see below).

#### Redirect URLs

The callback path is always `/users/auth/linkedin/callback`. LinkedIn requires each redirect URL to match exactly (no wildcards), so add one per host:

| Where | Redirect URL |
| --- | --- |
| Local development | `http://localhost:3000/users/auth/linkedin/callback` |
| Production | `https://<production host>/users/auth/linkedin/callback` |
| A Heroku review app | `https://<review app host>/users/auth/linkedin/callback` |

Every Heroku review app has its own hostname, so LinkedIn login only works on a review app once that app's URL has been added by hand. Most of the time it is simplest to leave review apps without credentials; the button stays hidden there.

### Configure the app

Set these environment variables:

| Variable | Value |
| --- | --- |
| `LINKEDIN_CLIENT_ID` | The app's Client ID |
| `LINKEDIN_CLIENT_SECRET` | The app's Primary Client Secret |

- **Locally:** uncomment them in your `.env` (see `.env.sample`).
- **Heroku:** `heroku config:set LINKEDIN_CLIENT_ID=... LINKEDIN_CLIENT_SECRET=... -a <app>`.

Treat the client secret like any other secret: don't commit it or paste it into chat, issues or pull requests.

## Troubleshooting

### The button doesn't appear

One or both variables are missing or blank. Restart the app after changing them.

### LinkedIn says the redirect URL doesn't match

The host you're using isn't in the app's **Authorized redirect URLs**, or the scheme or port differs (`http` versus `https`, `3000` versus another port). Add the exact URL, including the path `/users/auth/linkedin/callback`.

### LinkedIn says the scope is not authorized (`unauthorized_scope_error`)

The **Sign In with LinkedIn using OpenID Connect** product hasn't been added to the app. Request it on the app's **Products** tab.

### "LinkedIn didn't give us a verified email address"

Sign-in is refused when LinkedIn doesn't report the email as verified. The person can use email and password, or Google, instead.

### Someone signed up with LinkedIn and wants to use a different LinkedIn account

Signing in matches on the email, so a different LinkedIn account with a different email creates a separate user. Linking and unlinking are handled by support for now; the admin user page lists each user's auth identities.
