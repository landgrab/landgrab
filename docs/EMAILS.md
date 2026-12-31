# Emails

Landgrab sends emails to customers: password resets, subscription confirmations, gift invitations, reminders to redeem a subscription or choose a tile, and project update bulletins. This explains how to set up who they come from and what business details they show.

The email templates are in [app/views](../app/views) (look in the folders ending in `mailer`).

## Who emails come from

Every email is sent from one address, shown as the site's name. For example, with `SITE_TITLE` set to "Example Land Trust" and `EMAIL_FROM_ADDRESS` set to `hello@example.com`, customers see:

> Example Land Trust <hello@example.com>

| Setting | What it does | If not set |
| --- | --- | --- |
| `SITE_TITLE` | The name customers see as the sender. It's also the site's name everywhere else. | `LandGrab` |
| `EMAIL_FROM_ADDRESS` | The address emails are sent from. | `landgrab@example.com` |

Gift invitations also copy this address in, so replies and a record of each gift reach you.

Set `EMAIL_FROM_ADDRESS` to a real address you control in production. The placeholder address will not work.

## Business details in the footer

Every email ends with the name and postal address of the organisation that sent it. UK PECR (the Privacy and Electronic Communications Regulations) requires emails like these to say who is sending them and how to reach them by post.

| Setting | What it does | If not set |
| --- | --- | --- |
| `EMAIL_ORGANISATION_NAME` | The legal or trading name of the organisation. | The value of `SITE_TITLE` |
| `EMAIL_POSTAL_ADDRESS` | The organisation's postal address. | The words `ADDRESS NOT CONFIGURED` |

Always set `EMAIL_POSTAL_ADDRESS` in production. If you don't, customers will see "ADDRESS NOT CONFIGURED" in the footer.

Project update bulletins also have a link in the footer so customers can unsubscribe from them.

## Sending emails

Emails are queued as background jobs, which run inside the web process by default (see [SETUP.md](SETUP.md#background-jobs)), and delivered by [Postmark](https://postmarkapp.com). Set `POSTMARK_SERVER_API_TOKEN` to your Postmark server's API token.

- Postmark only sends from addresses or domains you've verified. Verify the `EMAIL_FROM_ADDRESS` address (or its domain) in Postmark first, or sends will be rejected.
- The default token, `POSTMARK_API_TEST`, accepts emails without delivering them. It's useful for review apps and trying things out.

Links in emails point at your site's domain. Set `APP_DOMAIN` to your site's domain (for example `example.com`). On Heroku, if it isn't set, links use the app's `herokuapp.com` address instead.

## Where to set these

- **Locally:** add them to your `.env` file. See `.env.sample` for examples.
- **Heroku:** set them as config vars. The email settings are also listed in `app.json`.

## Seeing what was sent

Emails are recorded so that admins can look back at them, except password reset emails and test sends of a bulletin. See "Email delivery" in the [glossary](../GLOSSARY.md).
