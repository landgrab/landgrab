# Checkout

The checkout process supports a user in buying a subscription.

Checkout relies on the user being authenticated in the app first;
they go to view any tile and can click the "subscribe" button
to subscribe to that tile.

As a pre-requisite, on arrival at the `checkout` page, we will
synchronously ensure that the user has been set up as a
customer on Stripe (see `StripeCustomerCreateJob`).

We'll set up a Stripe checkout session associated to the tile,
and render the checkout form via Stripe's JS SDK.

Refer to the [Stripe Embedded Checkout docs](https://docs.stripe.com/checkout/embedded/quickstart).

After checkout completes, the user is returned to the
`checkout_success_path` (with the `{CHECKOUT_SESSION_ID}`
template variable substituted by Stripe), and the subscription is
retrieved and its status checked.

If the session is complete but Stripe hasn't yet attached the subscription
to it, we don't wait (no blocking sleep): the user is redirected to their
subscriptions list with a flash asking them to refresh in a minute. The
Stripe webhook (`checkout.session.completed` / `customer.subscription.created`)
creates the subscription in the background regardless, so it will appear
even if they never return to the success page.

If the subscription is already redeemed (the user chose to redeem it
themselves, or it's a free trial), the user is redirected to its tile page, or
to the project page if it has no tile. Otherwise they are redirected to the
subscription page, where they can redeem it themselves or gift it.

Payment failure simply results in returning the user to checkout to retry.

## Checkout links

Links to checkout take the form:

`/checkout/checkout?tile=<tile>&price=<price>`

| Param | Required | Description |
| --- | --- | --- |
| `price` | Yes | Hashid of the `Price` to subscribe to |
| `tile` | No | Hashid of the `Tile` to associate with the subscription |
| `project` | No | Slug or hashid of the `Project`; only needed (to show the error page) when there is no `price` or `tile` to derive it from |
| `code` | No | `PromoCode` code to apply |
| `redemption_mode` | No | `self` or `gift` |

Checkout always happens within a project: the one the `price` belongs to (or else the `tile`'s, or else the
`project` param). If the price, tile and project param don't all agree, checkout is refused, and if none of them
identifies a project the user is sent to choose one. There is no default project.

The chosen tile (and project) is stored in the Stripe subscription's metadata.
Once checkout completes, `StripeSubscriptionCreateOrRefreshJob` links the tile
to the subscription, unless the tile has been linked to another subscription
in the meantime (in which case the subscription is created without a tile).

Users who aren't signed in are redirected to registration first. The checkout
link, query string included, is remembered and they are returned to it once they
have registered or signed in.

## Free trials without a card

A `PromoCode` with `free_trial_days` set (and no `stripe_id`) turns the checkout
link into a card-free trial: `/checkout/checkout?price=<price>&code=<code>`.

The checkout session is created with `payment_method_collection: 'if_required'`,
`subscription_data.trial_period_days`, and
`trial_settings.end_behavior.missing_payment_method: 'pause'`, so the customer
isn't asked for card details and the subscription is paused (Stripe status
`paused`) if no payment method has been added when the trial ends.
See the [Stripe docs](https://docs.stripe.com/payments/checkout/free-trials#free-trials-without-payment-method).

Create one from the Rails console: `PromoCode.create!(code: 'FREETRIAL', free_trial_days: 14)`.

## Trial referrals

An admin can give a user a link that offers a free trial in that user's name (a "trial referral"): the free-trial
checkout link above plus `referrer=<the user's referral token>`:

`/checkout/checkout?price=<price>&code=<code>&referrer=<referral_token>`

The admin generates it on the user's admin page by choosing a price (of a public project) and a free-trial
`PromoCode`; nothing is stored, and users can't create these themselves. Whoever follows it sees "Free trial from
<referrer>" on the sign-up page, at checkout and on the subscription, and is referred by that user (unless they already
have a referrer).

- The referrer is carried on the Stripe subscription metadata as `trial_referrer`, and
  `StripeSubscriptionCreateOrRefreshJob` stores it as `Subscription#trial_referrer`, along with
  `trial_started_at` from Stripe's `trial_start`.
- A user can only ever have one free trial (any free-trial code): anyone who has already had one is warned and
  checks out at the full price.
- Anything wrong with the link (unknown referrer or code, a code that isn't a free trial, the user following their own
  link) is shown as a warning, and the rest of the link still applies.
