# frozen_string_literal: true

module Webhook
  class StripeController < ApplicationController
    skip_before_action :authenticate_user!
    skip_before_action :verify_authenticity_token

    # Single source of truth for the events we act on (event type => handler method).
    # StripeWebhookSetupService subscribes the Stripe endpoint to exactly these.
    # See https://stripe.com/docs/api/events/types
    EVENT_HANDLERS = {
      'checkout.session.completed' => :checkout_session_completed,
      'customer.subscription.created' => :refresh_subscription,
      'customer.subscription.updated' => :refresh_subscription,
      'customer.subscription.deleted' => :refresh_subscription,
      'customer.subscription.paused' => :refresh_subscription,
      'customer.subscription.resumed' => :refresh_subscription,
      'customer.subscription.pending_update_applied' => :refresh_subscription,
      'customer.subscription.pending_update_expired' => :refresh_subscription,
      'customer.subscription.trial_will_end' => :refresh_subscription
    }.freeze

    def webhook
      @event = parse_event

      handler = EVENT_HANDLERS[@event.type]

      if handler
        __send__(handler)
      else
        # Acknowledge events we don't act on: erroring makes Stripe retry and eventually disable the endpoint
        Rails.logger.info("Ignoring unhandled Stripe event type: #{@event.type}")
      end

      head :ok
    end

    private

    def checkout_session_completed
      @checkout_session = @event.data.object

      subscription_stripe_id = @checkout_session.subscription

      StripeSubscriptionCreateOrRefreshJob.perform_later(subscription_stripe_id)
    end

    def refresh_subscription
      subscription_stripe_id = @event.data.object.id

      StripeSubscriptionCreateOrRefreshJob.perform_later(subscription_stripe_id)
    end

    def parse_event
      Stripe::Webhook.construct_event(payload, sig_header, endpoint_secret)
    rescue JSON::ParserError
      raise 'Invalid JSON'
    rescue Stripe::SignatureVerificationError => e
      raise "Invalid signature: #{e.message}"
    end

    def payload
      request.body.read
    end

    def sig_header
      request.headers['HTTP_STRIPE_SIGNATURE']
    end

    def endpoint_secret
      ENV.fetch('STRIPE_WEBHOOK_SIGNING_SECRET')
    end
  end
end
