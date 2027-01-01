# Social Auth

Landgrab lets people sign in or register with "Continue with Google" or "Continue with LinkedIn", alongside email and password. This uses [OmniAuth](https://github.com/omniauth/omniauth) via Devise.

Each provider's button is hidden unless both of its credentials are set, so the feature is safe to deploy before the credentials exist. Providers are independent: you can enable one, both or neither.

- [Google](#google)
- [LinkedIn](#linkedin)

## How it works

Each social sign-in is stored as an **auth identity**: a provider plus the provider's user id. A user can have one per provider. Nothing in the model is specific to either provider, and both share the same code. Password sign-in is unchanged.

### Signing in

When someone chooses "Continue with" a provider, the app first looks for an auth identity matching the provider's user id.

- **Found:** that user is signed in, whatever email the provider now reports. Changing the email on either side doesn't break the link.
- **Not found:** the app looks at the email the provider reports, which must be marked verified. Without a verified email, sign-in is refused.
  - If a user already has that email (compared case-insensitively), the sign-in is linked to them. See [Linking and passwords](#linking-and-passwords).
  - Otherwise a new user is created.

Cancelling at the provider, a provider error, or a missing verified email all return to the sign-in page with a `danger:` flash.

### New users

A user created through a provider gets their email and name from it. The name is filled in once, at sign-up, and never overwritten afterwards. They are given a random password they don't know, so "Forgot password" works as a way to add a real one.

Social sign-up behaves like email sign-up in other respects: the referral token survives the round trip to the provider, a gift redemption link returns to the right page after sign-in, and an admin can sign in with a provider like anyone else.

### Linking and passwords

A person with an existing email-and-password user links a provider by signing out and choosing "Continue with" that provider with the same email address. There is no way to link while signed in.

Password sign-up doesn't check that someone owns the email they register with, so an existing password can't be trusted. When a provider links to an existing user, that user's password is replaced with a random one and their remember-me sessions are ended. The person who owns the provider account is the only one who can get in, and they can set a new password with "Forgot password". Anyone who knew the old password is locked out. The sign-in that links says so.

A failed password sign-in suggests the social buttons and "Forgot your password?". Everyone sees the same message, so it never reveals whether an email has an account or a linked provider.

Someone who signs in with Google and later with LinkedIn, using the same verified email, ends up as one user with two auth identities. A provider account whose email differs from every user's email creates a separate user; accounts are never merged automatically. Someone with two emails can therefore end up with two users, and needs to contact support.

### Managing auth identities

The profile settings page lists the signed-in user's auth identities, and the admin user page lists any user's. Linking and unlinking are done by support.

## Google

Requires `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET`.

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

### Google redirect URIs

The callback path is always `/users/auth/google_oauth2/callback`. Google requires each redirect URI to match exactly (no wildcards), so add one per host:

| Where | Redirect URI |
| --- | --- |
| Local development | `http://localhost:3000/users/auth/google_oauth2/callback` |
| Production | `https://<production host>/users/auth/google_oauth2/callback` |
| A Heroku review app | `https://<review app host>/users/auth/google_oauth2/callback` |

Every Heroku review app has its own hostname, so Google sign-in only works on a review app once that app's URL has been added by hand. Most of the time it is simplest to leave review apps without credentials; the button stays hidden there.

### Configure the app for Google

| Variable | Value |
| --- | --- |
| `GOOGLE_CLIENT_ID` | The OAuth client ID, ending `.apps.googleusercontent.com` |
| `GOOGLE_CLIENT_SECRET` | The OAuth client secret |

See [Setting the variables](#setting-the-variables).

### Google troubleshooting

**Google shows "Error 400: redirect_uri_mismatch".** The host you're using isn't in the client's **Authorised redirect URIs**, or the scheme or port differs (`http` versus `https`, `3000` versus another port). Copy the exact URI from the error message into the client's list.

## LinkedIn

Requires `LINKEDIN_CLIENT_ID` and `LINKEDIN_CLIENT_SECRET`. This uses LinkedIn's "Sign In with LinkedIn using OpenID Connect" product.

### Create the LinkedIn app

You need a LinkedIn account, and a [LinkedIn Page](https://www.linkedin.com/help/linkedin/answer/a543852) for the organisation to associate the app with.

1. Open the [LinkedIn Developer Portal](https://www.linkedin.com/developers/apps) and choose **Create app**.
2. Set the app name and logo, choose the organisation's LinkedIn Page, and accept the terms.
3. On the **Products** tab, request **Sign In with LinkedIn using OpenID Connect**. It is approved straight away and grants the `openid`, `profile` and `email` scopes the app asks for.
4. On the **Auth** tab, copy the **Client ID** and **Primary Client Secret**.
5. Still on the **Auth** tab, under **Authorized redirect URLs for your app**, add the callback URL for every host that will use it (see below).

### LinkedIn redirect URLs

The callback path is always `/users/auth/linkedin/callback`. LinkedIn requires each redirect URL to match exactly (no wildcards), so add one per host:

| Where | Redirect URL |
| --- | --- |
| Local development | `http://localhost:3000/users/auth/linkedin/callback` |
| Production | `https://<production host>/users/auth/linkedin/callback` |
| A Heroku review app | `https://<review app host>/users/auth/linkedin/callback` |

Every Heroku review app has its own hostname, so LinkedIn sign-in only works on a review app once that app's URL has been added by hand. Most of the time it is simplest to leave review apps without credentials; the button stays hidden there.

### Configure the app for LinkedIn

| Variable | Value |
| --- | --- |
| `LINKEDIN_CLIENT_ID` | The app's Client ID |
| `LINKEDIN_CLIENT_SECRET` | The app's Primary Client Secret |

See [Setting the variables](#setting-the-variables).

### LinkedIn troubleshooting

**LinkedIn says the redirect URL doesn't match.** The host you're using isn't in the app's **Authorized redirect URLs**, or the scheme or port differs (`http` versus `https`, `3000` versus another port). Add the exact URL, including the path `/users/auth/linkedin/callback`.

**LinkedIn says the scope is not authorized (`unauthorized_scope_error`).** The **Sign In with LinkedIn using OpenID Connect** product hasn't been added to the app. Request it on the app's **Products** tab.

## Setting the variables

- **Locally:** uncomment them in your `.env` (see `.env.sample`).
- **Heroku:** `heroku config:set GOOGLE_CLIENT_ID=... GOOGLE_CLIENT_SECRET=... -a <app>` (or the `LINKEDIN_` pair).

Treat client secrets like any other secret: don't commit them or paste them into chat, issues or pull requests.

## Troubleshooting

### The button doesn't appear

One or both of that provider's variables are missing or blank. Restart the app after changing them.

### "<Provider> didn't give us a verified email address"

Sign-in is refused when the provider doesn't report the email as verified. The person can use email and password, or the other provider, instead.

### Someone signed up with one account and wants to use a different one

Signing in matches on the email, so a different provider account with a different email creates a separate user. Linking and unlinking are handled by support for now; the admin user page lists each user's auth identities.

See also each provider's own troubleshooting under [Google](#google-troubleshooting) and [LinkedIn](#linkedin-troubleshooting).
