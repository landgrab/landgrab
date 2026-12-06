# Google login: auth identities, auto-link on verified email, and takeover of unverified password users

Status: accepted

Users can sign in with Google as well as with email and password. Each Google sign-in is stored as an **auth identity** (provider plus the provider's user id), and a user can have several. The rules below are deliberate and non-obvious, so they are recorded together.

## Decisions

- **Google only for now, alongside passwords.** The model is provider-agnostic, but only Google is built. Password login is unchanged.
- **Sign-in looks up the auth identity by provider and uid first.** Only when none exists does it fall back to the email Google reports. The uid lookup always wins, so a later email change on either side never breaks an existing link.
- **Auto-link on verified email.** If there is no auth identity and Google reports a *verified* email that matches an existing user's email (case-insensitive), the Google sign-in is attached to that user. Without a verified email, sign-up is refused. We never create a second user with an email that already exists.
- **No match means a new user.** A Google sign-in whose email matches no user creates a separate user. There is no merge tooling, so someone with two emails can end up with two users and must contact support.
- **Auto-link takes over unverified password users.** Password sign-up does not verify email ownership (no `:confirmable`). Anyone could have registered `victim@example.com` with a password they know. So when Google auto-links to a user that has a password, the password is replaced with a random unusable one and remember-me sessions are invalidated. Only the Google-verified owner can get in; they can set a new password through "forgot password".
- **Google-created users have an unusable random password.** "Forgot password" doubles as "add a password".
- **Google prefills the name once, at sign-up.** It never overwrites the name later; email is taken as-is.
- **Same side effects as normal sign-up.** Referral and gift-redemption context survives the round trip to Google, so a Google sign-up produces the same user as an email sign-up.
- **Admins can sign in with Google** like any other user.
- **There is no "link while signed in" flow.** A user whose email matches simply signs out and uses "Continue with Google", which auto-links. The profile settings page only *lists* a user's auth identities. Unlinking is handled manually by support for now.
- **Failures** (cancelled, provider error, no verified email) redirect to sign-in with a `danger:` flash.

## Considered options

- **Refusing to auto-link and asking the user to log in first** is safer against account takeover but makes the common case (same email) clumsy. We chose auto-link plus the password takeover above.
- **Adding `:confirmable`** would let us trust password users' emails, but it is a much larger change to registration and to existing users.
- **Linking a Google account with a different email while signed in** was rejected: it allows one person's Google email to belong to another user, and a Google uid already linked elsewhere. Requiring the emails to match (the user edits their email first) removes both cases. With no link flow at all, the question does not arise.

## Consequences

- An email-matching auto-link permanently removes a password the user may have set; this is intentional.
- Google-only users with no password cannot be unlinked without leaving them locked out, which is why unlinking is a support action rather than a self-service button.
- Review apps need the Google OAuth credentials set, or the Google button stays hidden.
