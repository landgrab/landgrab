# frozen_string_literal: true

class CheckoutService
  REDEMPTION_MODE_KEY = :redemption_mode
  REDEMPTION_MODE_SELF = 'self'
  REDEMPTION_MODE_GIFT = 'gift'

  class << self
    # The Stripe Checkout Session parameters (less the return URL) for subscribing to a price, which belongs
    # to the project the subscription will be recorded against
    def session_payload(customer_id:, price:, tile: nil, promo_code: nil, redemption_mode: nil)
      {
        customer: customer_id,
        line_items: [{ price: price.stripe_id, quantity: 1 }],
        subscription_data: subscription_data(project: price.project, tile:, promo_code:, redemption_mode:),
        mode: 'subscription',
        ui_mode: 'embedded_page'
      }.merge(promo_code&.stripe_checkout_options || { allow_promotion_codes: true })
    end

    private

    def subscription_data(project:, tile:, promo_code:, redemption_mode:)
      # Data to be stored with the subscription: https://docs.stripe.com/api/checkout/sessions/create#create_checkout_session-subscription_data-metadata
      metadata = { project: project.hashid, tile: tile&.hashid, REDEMPTION_MODE_KEY => redemption_mode }
      { metadata: }.merge(promo_code&.stripe_trial_data || {})
    end
  end
end
