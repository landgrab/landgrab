# frozen_string_literal: true

require 'capybara/rspec'
require 'capybara/playwright'

# Walkthroughs are browser-driven system specs (spec/walkthroughs) that record screenshots and a video of a key
# user flow for reviewers (see "Walkthrough" in GLOSSARY.md). They are tagged `:walkthrough` and skipped by default;
# run them with `bin/rspec --tag walkthrough`. Captures land in tmp/walkthroughs/<walkthrough>/.
#
# Set HEADED=1 to watch the browser while debugging.
module Walkthrough
  PLAYWRIGHT_VERSION = Playwright::COMPATIBLE_PLAYWRIGHT_VERSION
  CURRENT_NAME = Concurrent::AtomicReference.new
  OUTPUT_DIR = Rails.root.join('tmp/walkthroughs')
  VIEWPORT = { width: 1280, height: 800 }.freeze

  # Hosts the app loads assets from; their requests are answered locally so runs are fast, deterministic and offline.
  MAP_TILE_HOSTS = %r{tile\.openstreetmap\.org|google\.cn/maps/vt}
  WHAT3WORDS_SDK_HOST = /assets\.what3words\.com/
  STRIPE_JS_HOST = %r{js\.stripe\.com/v3}

  # Analytics and error reporting never need to hear about walkthrough traffic
  ANALYTICS_HOSTS = /mixpanel|clarity\.ms|googletagmanager|google-analytics|sentry/

  # Stands in for Stripe.js: mounts a placeholder where Stripe's embedded checkout would appear
  STRIPE_JS_STUB = <<~JS
    window.Stripe = function () {
      return {
        initEmbeddedCheckout: async function () {
          return {
            mount: function (selector) {
              // The real Stripe.js also needs a moment, by which time the page has rendered the mount point
              setTimeout(function () {
                document.querySelector(selector).innerHTML =
                  '<div class="card"><div class="card-body text-center py-5">' +
                  '<h2 class="h5">Stripe embedded checkout</h2><p class="text-muted mb-0">(stubbed for this walkthrough)</p>' +
                  '</div></div>';
              }, 200);
            }
          };
        }
      };
    };
  JS

  # Stands in for the what3words SDK, whose grid overlay is optional decoration on the maps
  WHAT3WORDS_SDK_STUB = 'window.what3words = { api: { gridSectionGeoJson: function () { return new Promise(function () {}); } } };'

  # Served in place of every map tile (as SVG, since text bodies are all the Playwright client can fulfil reliably)
  BLANK_TILE_SVG = '<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256"><rect width="256" height="256" fill="#e4efe0" stroke="#d3e2cd"/></svg>'

  class << self
    def current_name
      CURRENT_NAME.get
    end

    def current_name=(name)
      CURRENT_NAME.set(name)
    end

    def directory_for(name)
      OUTPUT_DIR.join(name)
    end

    def stub_external_services(page)
      page.route(ANALYTICS_HOSTS, ->(route, _) { route.abort })
      page.route(MAP_TILE_HOSTS, lambda { |route, _|
        route.fulfill(status: 200, contentType: 'image/svg+xml', body: BLANK_TILE_SVG)
      })
      page.route(STRIPE_JS_HOST, lambda { |route, _|
        route.fulfill(status: 200, contentType: 'application/javascript', body: STRIPE_JS_STUB)
      })
      page.route(WHAT3WORDS_SDK_HOST, lambda { |route, _|
        route.fulfill(status: 200, contentType: 'application/javascript', body: WHAT3WORDS_SDK_STUB)
      })
    end
  end

  # Helpers available inside a walkthrough
  module Helpers
    # Saves a numbered, named screenshot of the current page, e.g. `capture 'project page'` => 01-project-page.png.
    # Pass `full: true` to capture the whole page rather than just the window.
    def capture(label, full: false)
      path = next_capture_path(label)
      page.driver.with_playwright_page { |playwright_page| playwright_page.screenshot(path:, fullPage: full) }
    end

    # Saves a screenshot of how an email looks when opened, from the `Mail::Message` it was delivered as
    def capture_email(mail, label)
      html = (mail.html_part || mail).body.decoded
      path = next_capture_path(label)
      page.driver.with_playwright_page do |playwright_page|
        email_page = playwright_page.context.new_page
        email_page.set_viewport_size(width: 720, height: 800)
        email_page.set_content(html)
        email_page.screenshot(path:, fullPage: true)
        email_page.close
      end
    end

    # Waits for the email to a recipient to be delivered (mail is sent from a background job)
    def delivered_email_to(address, timeout: 5)
      deadline = Time.current + timeout
      loop do
        mail = ActionMailer::Base.deliveries.reverse.find { |delivery| delivery.to.include?(address) }
        return mail if mail
        raise "No email delivered to #{address}" if Time.current > deadline

        sleep 0.1
      end
    end

    private

    def next_capture_path(label)
      @capture_count = (@capture_count || 0) + 1
      dir = Walkthrough.directory_for(Walkthrough.current_name)
      FileUtils.mkdir_p(dir)
      dir.join(format('%<n>02d-%<label>s.png', n: @capture_count, label: label.parameterize)).to_s
    end
  end
end

Capybara.register_driver(:walkthrough) do |app|
  Capybara::Playwright::Driver.new(
    app,
    playwright_cli_executable_path: "npx --yes playwright@#{Walkthrough::PLAYWRIGHT_VERSION}",
    browser_type: :chromium,
    headless: ENV['HEADED'].blank?,
    viewport: Walkthrough::VIEWPORT,
    record_video_size: Walkthrough::VIEWPORT
  ).tap do |driver|
    driver.on_save_screenrecord do |video_path|
      dir = Walkthrough.directory_for(Walkthrough.current_name)
      FileUtils.mkdir_p(dir)
      FileUtils.cp(video_path, dir.join('walkthrough.webm'))
    end
  end
end

Capybara.server = :puma, { Silent: true }

# Pages load Bootstrap and Leaflet from their CDNs, which can be slow on a busy network or CI runner
Capybara.default_max_wait_time = 10

RSpec.configure do |config|
  config.include Walkthrough::Helpers, :walkthrough

  config.define_derived_metadata(file_path: %r{spec/walkthroughs/}) do |metadata|
    metadata[:type] = :system
    metadata[:walkthrough] = true
  end

  # Skipped unless asked for (`--tag walkthrough`), to keep `bin/rspec` fast
  config.filter_run_excluding :walkthrough

  config.before(:each, :walkthrough) do |example|
    # The browser talks to the app over localhost; everything else stays blocked (or stubbed) as in other specs
    WebMock.disable_net_connect!(allow_localhost: true)
    driven_by :walkthrough
    # Emails and other background jobs run straight away, as the flow in the browser would expect them to
    @previous_queue_adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :inline
    Walkthrough.current_name = example.metadata[:walkthrough_name] || example.example_group.description.parameterize
    FileUtils.rm_rf(Walkthrough.directory_for(Walkthrough.current_name))
    page.driver.with_playwright_page { |playwright_page| Walkthrough.stub_external_services(playwright_page) }
  end
end

RSpec.configure do |config|
  config.after(:each, :walkthrough) do
    WebMock.disable_net_connect!
    ActiveJob::Base.queue_adapter = @previous_queue_adapter
  end
end
