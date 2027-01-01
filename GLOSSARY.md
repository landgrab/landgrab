# Landgrab

Landgrab lets people subscribe to individual What3Words squares of land ("tiles"), for themselves or as a gift, and lets admins keep subscribers updated about the land they support.

## Land

**Project**:
A conservation or rewilding initiative, managed independently of other projects (with its own stakeholders and landowners), that owns a set of plots and offers prices, with its own project page showing its plots together on a map.
_Avoid_: Campaign, site

**Project scope**:
The project a page or journey belongs to, implied by the page itself (a project page, or a plot or tile within it). Prices are only ever shown, and a subscription only ever started, within a project scope; a page with no project scope (such as the project chooser) shows none. The subscriptions page gains one when a project is chosen on it, or when there is only one public project.
_Avoid_: Current project, project context

**Project chooser**:
The page listing the public projects, for someone who has arrived without a project scope. It is the deliberate step for moving from one project to another, and exists only while there are two or more public projects.
_Avoid_: Project switcher, project picker

**Plot**:
A named, bounded area of land that always belongs to a project, made up of tiles.
_Avoid_: Parcel, field, area

**Tile**:
A single What3Words square of land, normally within a plot, which can belong to only one subscription at a time. A tile without a plot is orphaned and has no project scope.
_Avoid_: Square, lot, parcel

**Drone survey**:
Aerial imagery of one plot captured by drone on a single date, shown on maps in place of the usual satellite imagery wherever it covers the land. A plot can have many, so its history is kept as the land changes.
_Avoid_: Survey, flight, capture, orthophoto

**Tile video**:
A short drone clip of one tile that starts close above its centre and ends high above it, so the view zooms out from the tile to the land around it. A clip filmed while descending is reversed in editing.
_Avoid_: Zoom video, tile flyover, drone survey (which covers a whole plot)

**Tile video route**:
The drone's planned path for filming a tile video of each chosen tile of a plot in turn, either every tile or only those with a usable subscription. A long plot's route is split into parts, each short enough for one battery.
_Avoid_: Flight plan, mission, waypoint file

**What3Words address**:
The three-word identifier of a tile's square (written `///a.b.c`).
_Avoid_: W3W code, location

**Available tile**:
A tile with no current subscription, or whose latest subscription has been cancelled, so anyone can take it.
_Avoid_: Free tile, unclaimed tile

**Unavailable tile**:
A tile whose latest subscription has not been cancelled, so no one else can take it.
_Avoid_: Taken tile, claimed tile, redeemed tile

## Subscribing

**Subscription**:
A recurring Stripe payment for one tile in a project, paid by a subscriber and enjoyed by a redeemer. It is only ever created for a registered user, so the subscriber always has a Stripe customer; guests may see prices but must register to pay.
_Avoid_: Membership, purchase, order

**Subscriber**:
The user who pays for a subscription.
_Avoid_: Buyer, customer, payer

**Redeemer**:
The user who enjoys a subscription's tile; either the subscriber themselves or the person they gifted it to.
_Avoid_: Recipient, giftee, holder, owner

**Redeem**:
To become the redeemer of a subscription, either by redeeming your own or by accepting a redemption invite.
_Avoid_: Claim, accept

**Gifted tile**:
A tile whose usable subscription a user pays for while someone else redeems it.
_Avoid_: Given tile, present

**Referred tile**:
A tile whose usable subscription is paid for by one of a user's referees, whoever redeems it.
_Avoid_: Referral tile, referee tile

**Choose a tile**:
The step where a redeemer picks an available tile for a usable subscription that has no tile yet.
_Avoid_: Claim, link, assign, allocate

**Reminder**:
An email, with a subject and message an admin writes per project, that nudges a user to take the next step after registering. It is sent a set number of days after the step became available, and only by a project that has written its copy. The kinds are the tile reminder and the redemption reminder.
_Avoid_: Nudge, chaser, follow-up

**Tile reminder**:
An email nudging a redeemer to choose a tile for a usable subscription that still has none, sent 3, 10 and 30 days after they became its redeemer, or up to 3 days late if a run was missed. Its subject and message are written by an admin per project; a project must have both or neither, and sends no tile reminders without both. Each is recorded as a tile reminder delivery, so a redeemer is never sent the same reminder twice, nor an earlier one after a later one.
_Avoid_: Nudge, chaser, follow-up

**Tile reminder delivery**:
The email delivery of one tile reminder to one user.
_Avoid_: Recipient, send, email

**Redemption reminder**:
An email nudging a subscriber to redeem a usable subscription that still has no redeemer, either themselves or by gifting it, sent 3, 10 and 30 days after the subscription was created, or up to 3 days late if a run was missed. It isn't sent while the subscription has a redemption invite with an email address, as it has then been gifted. Its subject and message are written by an admin per project; a project must have both or neither, and sends no redemption reminders without both. Each is recorded as a redemption reminder delivery, so a subscriber is never sent the same reminder twice, nor an earlier one after a later one.
_Avoid_: Nudge, chaser, follow-up

**Redemption reminder delivery**:
The email delivery of one redemption reminder to one user.
_Avoid_: Recipient, send, email

**Subscription confirmation email**:
An email to a subscription's subscriber, sent once, 30 minutes after Stripe first reports the subscription, confirming it and pointing to the next step. The delay gives the subscriber time to choose a tile first. Its subject and an intro are written by an admin per project; a project must have both or neither, and sends none without both. After the intro it says if the subscription is a free trial, links to the tile if one has been chosen, and otherwise nudges the next step: to redeem or gift the subscription if it has no redeemer, or to choose a tile if the redeemer has not (naming the redeemer when they are someone else). It is skipped if, by then, the subscription is gone or no longer usable or the project has cleared its copy. It is not the welcome a user sees on registering (the journey) nor a project's welcome text.
_Avoid_: Welcome email

**Email copy**:
The part of a project's tile reminder, redemption reminder or subscription confirmation email that an admin writes: its subject and its message (or intro). It sits inside the email's fixed framing: a greeting before it, and after it whatever that email adds (a button, and for the confirmation email lines that depend on the subscription), then the business details.
_Avoid_: Template, body

**Gift**:
A subscription whose subscriber and redeemer are different users. Whether a paid subscription is meant as a gift can be chosen at checkout; a free trial is never a gift.
_Avoid_: Present, gift subscription

**Redemption invite**:
A tokenised link a subscriber shares with a gift recipient so they can redeem the gift. A subscription has at most one, and it can no longer be changed once the subscription is redeemed. The subscriber or an admin can change the recipient's name or email; changing the email makes the old link stop working and emails the new address. Blanking the email stops the link working without sending anything.
_Avoid_: Gift link, claim link

**Redemption invite delivery**:
The email delivery of one redemption invite to its recipient, who may not be a user yet. An invite is emailed again, and so has a new delivery, whenever its email is changed.
_Avoid_: Invite email, recipient

**Price**:
A project's offered subscription option, with a title, a displayed amount and a Stripe price.
_Avoid_: Plan, tier, product

**Promo code**:
A code applied at checkout that either gives a Stripe discount or starts a free trial.
_Avoid_: Coupon, voucher, discount code

**Free trial**:
A card-free introductory period granted by a promo code, after which an unpaid subscription is paused. A user can have only one free trial, whichever promo code or trial referral it came from. A subscription that starts as a free trial is redeemed by its subscriber from the start, so it is never a gift.
_Avoid_: Trial period

**Usable subscription**:
A subscription that currently entitles its redeemer to a tile, meaning it is active, in a free trial, or past due (a grace period while a failed payment is retried).
_Avoid_: Valid subscription, live subscription

## Updates

**Post**:
An admin-written update, optionally published at a set time, shown to the users who may view it.
_Avoid_: Article, news item, update

**Postable**:
A tile, plot, project or team that a post is attached to; a post is viewable by users connected to any of its postables.
_Avoid_: Target, tag

**Post association**:
The link attaching a post to one postable; a What3Words address mentioned in a post's body creates one for that tile automatically.
_Avoid_: Tag, target, link

**Viewer**:
A user who may view a post: the subscriber or redeemer of a usable subscription on a tile the post is attached to, or on a tile within a plot or project it is attached to, or a member of a team it is attached to.
_Avoid_: Reader, audience member

**Comment**:
A user's reply on a post, which may be public or private.
_Avoid_: Reply, message

**Admin link**:
A link in admin-written content to a page under `/admin`, which only admins can open, so subscribers would reach a dead end. Content may not contain one; it should link to the corresponding public page instead.
_Avoid_: Backend link, internal link

**Bulletin**:
An email an admin composes to tell users about one or more posts, made of an optional intro and a preview of each post with a link to read it. Every post in a bulletin must have exactly the same users able to view it, and those users are the bulletin's audience. It is a draft until an admin confirms it, which requires every post to be published, and cannot be changed once confirmed.
_Avoid_: Campaign, newsletter, mailing, broadcast

**Audience**:
The users who receive a bulletin: the viewers of every post in it, which is the same set for each post.
_Avoid_: Recipients, mailing list, subscribers

**Email delivery**:
The record of one email to one recipient, noting the address and subject it went out with and whether it has been sent. The recipient is normally a user, but not always (a redemption invite goes to someone who may not have registered). Every kind of email the site sends is recorded this way, for an admin to look back on, except password resets and test sends of a bulletin.
_Avoid_: Recipient, send, email log

**Bulletin delivery**:
The email delivery of one bulletin to one user.
_Avoid_: Recipient, send, email

## Images

**Hero image**:
The optional wide banner image shown for a project, plot or post; a placeholder is shown when there is none.
_Avoid_: Banner, cover image, main image

**Logo**:
The optional small, square identifying image for a project or team.
_Avoid_: Icon, avatar, badge

**Media library**:
The set of images an admin has added to a post, bulletin, project, plot or team, by uploading a file or giving an image's URL, available to insert into any of that record's text fields. Adding an image also inserts it at the cursor.
_Avoid_: Gallery, attachments, other images

**Alt text**:
The short description of an image for people who can't see it, stored once per image and reused wherever the image is inserted; it is what the admin typed when adding the image, or otherwise starts as a cleaned-up version of the image's file name.
_Avoid_: Caption, title, description

**Video thumbnail**:
The still image YouTube provides for a video, stored in a post's media library and shown in the post's preview in place of the video itself. A video is only ever played from the post body.
_Avoid_: Screenshot, poster, video preview

## People

**User**:
A registered person who can subscribe to tiles, redeem gifts, view posts and comment.
_Avoid_: Member, account

**Social auth**:
Signing in or registering with an external provider, such as Google or LinkedIn, instead of an email and password.
_Avoid_: Social sign-in, SSO

**Auth identity**:
A user's sign-in with an external provider, such as Google or LinkedIn, which lets them sign in without a password. A user can have several, and each belongs to exactly one user.
_Avoid_: Linked account, social account

**Admin**:
A user who manages projects, plots, tiles and posts.
_Avoid_: Staff, moderator

**Team**:
An organisation that groups users, with its own team page; posts can be attached to it and its team tiles are shown together on a map.
_Avoid_: Organisation, group, company

**Team tile**:
A tile redeemed by a member of a team through a usable subscription.
_Avoid_: Team land, group tile

**Referrer**:
The user who brought another user to Landgrab, either through their referral link or by gifting them a subscription they redeemed.
_Avoid_: Inviter, affiliate

**Referee**:
A user who has a referrer; each user has at most one, fixed when they first sign up via a referral link or redeem a gift.
_Avoid_: Referral, invitee, recruit

**Trial referral**:
A link an admin issues for a referrer, combining a price, a free-trial promo code and that referrer, so whoever follows it sees "free trial from <referrer>" and is referred by them. Users cannot create these themselves; their own referral link never carries a trial. One link can be followed by any number of people, each of whom can use it for only one free trial.
_Avoid_: Trial gift, trial invite

**Trial referrer**:
The referrer a free-trial subscription came from, recorded on the subscription so it can still say "free trial from <referrer>" after the trial ends, even if the subscriber's own referrer changes later.
_Avoid_: Trial sender

**Journey**:
How a user arrives at registration, which decides the welcome they see: either direct or invited.
_Avoid_: Funnel, source, flow

**Direct journey**:
A visitor who registers without having been sent a link by anyone, usually to subscribe to a tile themselves.

**Invited journey**:
A visitor who registers because they were sent a link: a redemption invite, a free-trial link, a referral link or a trial referral. It describes how someone arrives, not who they are, so an invited user is not necessarily a referee.
_Avoid_: Referred buyer

## Maps

**Map layer**:
One of the alternative backgrounds a person can switch between on a map, such as Google satellite imagery, OpenStreetMap, Esri Satellite or MapTiler Satellite. Tiles and plots are drawn on top of whichever layer is chosen.
_Avoid_: Basemap, base layer, map style

## Testing

**Walkthrough**:
A named, end-to-end run through one key user flow (such as subscribing to a tile), recorded as screenshots and a video so reviewers can see what a change does.
_Avoid_: Journey (already means how a user arrives at registration), scenario, flow test
