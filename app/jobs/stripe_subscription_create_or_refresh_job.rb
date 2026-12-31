# frozen_string_literal: true

class StripeSubscriptionCreateOrRefreshJob < ApplicationJob
  queue_as :default

  def perform(subscription_stripe_id)
    @subscription_stripe_id = subscription_stripe_id

    stripe_subscription # Pre-fetch from Stripe API (to minimise lock time)

    create_or_refresh_subscription.tap do |subscription|
      SubscriptionConfirmationDelivery.queue_for(subscription) if @newly_created
    end
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid => e
    # Another job (e.g. from a second webhook) created this subscription after our lookup missed it.
    # Retry once: the lookup now finds the existing record and refreshes it under lock.
    raise if @retried_after_concurrent_create || !concurrent_create?(e)

    @retried_after_concurrent_create = true
    retry
  end

  private

  def create_or_refresh_subscription
    @subscription = Subscription.create_with(stripe_status: extract_status)
                                .find_or_create_by(stripe_id: @subscription_stripe_id)
    @newly_created = newly_created?(@subscription) # worked out before with_lock, which reloads the record

    @subscription.with_lock do
      @subscription.subscriber = subscriber_user
      @subscription.redeemer ||= subscriber_user if redeem_by_subscriber?

      @subscription.project ||= metadata_project
      @subscription.tile ||= metadata_tile
      @subscription.trial_referrer ||= metadata_trial_referrer
      @subscription.trial_started_at ||= extract_trial_started_at

      @subscription.update!(
        stripe_status: extract_status,
        price_pence: extract_price_pence,
        recurring_interval: extract_recurring_interval
      )
    end

    @subscription
  end

  def newly_created?(subscription)
    subscription.new_record? || subscription.previously_new_record?
  end

  # A free trial can't be gifted (see "Free trial" in GLOSSARY.md), so its subscriber redeems it when it is first created
  def redeem_by_subscriber?
    metadata_redemption_mode_self? || (@newly_created && extract_trial_started_at.present?)
  end

  def concurrent_create?(error)
    error.is_a?(ActiveRecord::RecordNotUnique) || error.record.errors.of_kind?(:stripe_id, :taken)
  end

  def extract_price_pence
    subscription_item.fetch(:price).fetch(:unit_amount) * subscription_item.fetch(:quantity)
  end

  def extract_recurring_interval
    subscription_item.fetch(:price).fetch(:recurring).fetch(:interval)
  end

  # Checkout subscribes to a single price, so the first item is the only one
  def subscription_item
    stripe_subscription.fetch(:items).fetch(:data).fetch(0)
  end

  def extract_trial_started_at
    trial_start = stripe_subscription[:trial_start]
    Time.zone.at(trial_start) if trial_start.present?
  end

  def extract_status
    stripe_subscription.fetch(:status)
  end

  def fetch_subscription
    Stripe::Subscription.retrieve(@subscription_stripe_id).to_hash
  end

  def stripe_subscription
    @stripe_subscription ||= fetch_subscription
  end

  def subscriber_user
    @subscriber_user ||= User.find_by!(stripe_customer_id: stripe_subscription.fetch(:customer))
  end

  def subscription_metadata
    @subscription_metadata ||= stripe_subscription.fetch(:metadata)
  end

  def metadata_project
    return unless subscription_metadata.key?(:project)

    Project.find_by_hashid!(subscription_metadata.fetch(:project))
  end

  def metadata_tile
    return unless subscription_metadata.key?(:tile)

    tile = Tile.find_by_hashid!(subscription_metadata.fetch(:tile))

    # Ignore tile chosen metadata if it's since been linked to another subscription. A cancelled one
    # doesn't count, matching what checkout allows.
    return if tile.unavailable?(allow_cancelled: true)

    tile
  end

  def metadata_trial_referrer
    return unless subscription_metadata.key?(CheckoutService::TRIAL_REFERRER_KEY)

    User.find_by_hashid(subscription_metadata.fetch(CheckoutService::TRIAL_REFERRER_KEY))
  end

  def metadata_redemption_mode
    return unless subscription_metadata.key?(CheckoutService::REDEMPTION_MODE_KEY)

    subscription_metadata.fetch(CheckoutService::REDEMPTION_MODE_KEY)
  end

  def metadata_redemption_mode_self?
    metadata_redemption_mode == CheckoutService::REDEMPTION_MODE_SELF
  end
end
