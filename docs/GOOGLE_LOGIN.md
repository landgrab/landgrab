# Google Login

Landgrab lets people sign in or register with "Continue with Google", alongside email and password. This uses [OmniAuth](https://github.com/omniauth/omniauth) via Devise.

The button is hidden unless both `GOOGLE_CLIENT_ID` and `GOOGLE_CLIENT_SECRET` are set, so the feature is safe to deploy before the credentials exist.

## How it works

Each Google sign-in is stored as an **auth identity** (a provider plus the provider's user id), and a user can have several. The rules are deliberate and not all obvious, so they are written down here.

- **Google only for now, alongside passwords.** The model is provider-agnostic, but only Google is built. Password login is unchanged.
- **Sign-in looks up the auth identity by provider and uid first.** Only when none exists does it fall back to the email Google reports. The uid lookup always wins, so a later email change on either side never breaks an existing link.
- **Auto-link on verified email.** If there is no auth identity and Google reports a *verified* email that matches an existing user's email (case-insensitive), the Google sign-in is attached to that user. Without a verified email, sign-in is refused. We never create a second user with an email that already exists.
- **No match means a new user.** A Google sign-in whose email matches no user creates a separate user. There is no merge tooling, so someone with two emails can end up with two users and must contact support.
- **Auto-link takes over unverified password users.** Password sign-up does not verify email ownership (there is no `:confirmable`), so anyone could have registered `victim@example.com` with a password they know. When Google auto-links to an existing user, their password is therefore replaced with a random unusable one and their remember-me sessions are ended. Only the Google-verified owner can get in, and they can set a new password through "Forgot password". This is intentional.
- **Google-created users have an unusable random password.** "Forgot password" doubles as "add a password".
- **Google prefills the name once, at sign-up.** It never overwrites the name later; the email is taken as-is.
- **Same side effects as normal sign-up.** The referral token survives the round trip to Google, and gift redemption already returns to the stored location after sign-in, so a Google sign-up produces the same user as an email sign-up.
- **Admins can sign in with Google** like any other user.
- **There is no "link while signed in" flow.** A user whose email matches signs out and uses "Continue with Google", which auto-links. A Google account with a *different* email creates a separate user rather than linking, which avoids one person's Google email belonging to another user, or a Google uid already linked elsewhere. The profile settings page and the admin user page only *list* a user's auth identities. Unlinking is a manual task for support, which also means a Google-only user can't lock themselves out.
- **Failures** (cancelled, provider error, no verified email) go back to the sign-in page with a `danger:` flash.

### Alternatives we rejected

- **Refusing to auto-link and asking the user to log in first** is safer against account takeover but makes the common case (same email) clumsy. We chose auto-link plus the password replacement above.
- **Adding `:confirmable`** would let us trust password users' emails, but is a much larger change to registration and to existing users.
- **Linking a Google account with a different email while signed in** was rejected for the reasons above.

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

Sign-in is refused when Google doesn't report the email as verified. There is no way around this by design; the person can use email and password instead.

### Someone signed up with Google and wants to use a different Google account

Signing in matches on the email, so a different Google account with a different email creates a separate user. Linking and unlinking are handled by support for now; the admin user page lists each user's auth identities.
