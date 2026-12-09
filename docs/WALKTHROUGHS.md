# Walkthroughs

A **walkthrough** is a named, end-to-end spec that drives a real browser through one key user flow and records
screenshots and a video of it, so reviewers can see what a change does (see "Walkthrough" in `GLOSSARY.md`).

They are Capybara system specs in `spec/walkthroughs`, driven by Playwright (via `capybara-playwright-driver`).
They are tagged `:walkthrough` automatically and skipped by a plain `bin/rspec`.

## Running locally

```bash
npx --yes playwright@1.65.1 install chromium   # once; the version is Playwright::COMPATIBLE_PLAYWRIGHT_VERSION
bin/rspec --tag walkthrough
HEADED=1 bin/rspec --tag walkthrough           # watch the browser
```

Captures are written to `tmp/walkthroughs/<walkthrough>/`: numbered screenshots (`01-project-page.png`, ...) and
`walkthrough.webm`. `tmp/` is git-ignored.

## In CI

`.github/workflows/walkthroughs.yml` runs them on every pull request and uploads two artifacts,
`walkthrough-screenshots` and `walkthrough-videos` (kept 90 days; re-run the workflow to regenerate them).
A comment on the PR links to the run. A failing walkthrough fails the check. Fork PRs get the artifacts but no comment.

## Writing one

- Add `spec/walkthroughs/<flow>_spec.rb`; call `capture 'step name'` at each moment a reviewer should see (`full: true` for the whole page).
- `capture_email(delivered_email_to('someone@example.com'), 'invitation email')` screenshots an email as the recipient would see it.
  Background jobs run inline during walkthroughs, so emails are delivered by the time the page responds.
- Assert on the page before each `capture`, so a screenshot is never taken mid-load.
- Everything external is stubbed so runs are fast and offline (see `spec/support/walkthrough.rb`): map tiles,
  Stripe.js, the what3words SDK and analytics are answered in the browser, and Stripe's API with WebMock
  (`stub_stripe_api`). Checkout shows a labelled placeholder where Stripe's form would be.
