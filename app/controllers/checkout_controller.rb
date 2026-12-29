# frozen_string_literal: true

class CheckoutController < ApplicationController
  include TrialReferralCheckout

  skip_before_action :authenticate_user!, only: %i[checkout generate]

  before_action :ensure_stripe_enrollment, only: %i[checkout]

  before_action :set_tile, only: %i[checkout]
  before_action :set_price, only: %i[checkout]
  before_action :set_project, only: %i[checkout]
  before_action :set_redemption_mode, only: %i[checkout]
  before_action :set_promo_code, only: %i[checkout]
  before_action :apply_trial_referral, only: %i[checkout]

  # Request params safe to record with a checkout error, to help work out how the user got there
  CHECKOUT_LOG_PARAMS = %w[price tile project redemption_mode].freeze

  PROMO_CODE_USED_STRIPE_MESSAGE = 'This promotion code cannot be redeemed because the associated customer has prior transactions.'
  PROMO_CODE_EXPIRED_STRIPE_PREFIX = 'Coupon expired'
  PROMO_CODE_USED_MESSAGE = "You've already used this promo code so can't subscribe with this again"
  PROMO_CODE_EXPIRED_MESSAGE = 'Sorry, this promo code has expired'

  SUBSCRIPTION_PENDING_MESSAGE = "Thanks! We're still setting up your subscription, which can take a minute. " \
                                 'Please refresh this page shortly and it will appear here.'

  # See docs/CHECKOUT.md
  def checkout
    unless user_signed_in?
      redirect_to new_user_registration_path,
                  flash: { notice: 'Please register so we can link the subscription to an account' }
      return
    end

    @stripe_err = checkout_refusal || create_stripe_checkout

    log_error("Checkout error: #{@stripe_err}", referrer: request.referer, params: request.query_parameters.slice(*CHECKOUT_LOG_PARAMS)) if @stripe_err.present?
    log_event_mixpanel('Checkout: Checkout', { authed: user_signed_in? })
  end

  def generate
    log_event_mixpanel('Checkout: Generate', { authed: user_signed_in? })

    # Redirect to support legacy links; 'generate' is no longer supported
    redirect_to checkout_checkout_path(code: params[:code], price: params[:price], tile: params[:tile])
  end

  def success
    log_event_mixpanel('Checkout: Success')

    return redirect_to_unknown_checkout if params[:session_id].blank?

    session = retrieve_authorised_checkout_session

    return redirect_to subscriptions_path, flash: { danger: 'Subscription not completed.' } unless session.status == 'complete'

    # Stripe can take a moment to link the subscription to a completed session; the webhook creates it regardless
    return redirect_to subscriptions_path, flash: { info: SUBSCRIPTION_PENDING_MESSAGE } if session.subscription.blank?

    subscription_id = session.subscription
    @subscription = StripeSubscriptionCreateOrRefreshJob.perform_now(subscription_id)

    redirect_to after_subscription_success_location, flash: { success: 'Subscription created successfully!' }
  rescue Stripe::InvalidRequestError => e
    # Only a session Stripe doesn't know about is expected, e.g. from a mistyped or truncated link
    raise e unless e.code == 'resource_missing' && e.param == 'session'

    redirect_to_unknown_checkout
  end

  private

  def redirect_to_unknown_checkout
    redirect_to subscriptions_path, flash: { danger: "We couldn't find that checkout. Any completed subscription is listed below." }
  end

  def build_success_url
    # Manually build URL because encoding '{' and '}' breaks Stripe's template variable substitution
    "#{checkout_success_url}?session_id={CHECKOUT_SESSION_ID}"
  end

  # Why a checkout can't be started (nil if it can)
  def checkout_refusal
    return 'The tile and price you chose belong to different projects' if @projects_mismatch
    return 'You did not select a price' if @price.nil?

    'Sorry, that tile has already been taken' if @tile&.unavailable?(allow_cancelled: true)
  end

  def create_stripe_checkout
    @stripe_checkout = Stripe::Checkout::Session.create(
      CheckoutService.session_payload(customer_id: current_user.stripe_customer_id, price: @price, tile: @tile,
                                      promo_code: @promo_code, redemption_mode: @redemption_mode,
                                      trial_referrer: @trial_referrer)
                     .merge(return_url: build_success_url)
    )
    nil # return no error
  rescue Stripe::InvalidRequestError => e
    raise e unless e.message == PROMO_CODE_USED_STRIPE_MESSAGE || e.message.start_with?(PROMO_CODE_EXPIRED_STRIPE_PREFIX)

    e.message == PROMO_CODE_USED_STRIPE_MESSAGE ? PROMO_CODE_USED_MESSAGE : PROMO_CODE_EXPIRED_MESSAGE
  end

  # A checkout always happens within a project: the one the price (or else the tile, or else an explicit
  # `project` param) belongs to. Anything that points at a different project is refused rather than guessed at.
  def set_project
    projects = [@price&.project, @tile&.project, requested_project].compact.uniq
    @project = projects.first
    return redirect_to(projects_path, flash: { danger: 'Please choose a project before subscribing' }) if @project.nil?

    @projects_mismatch = projects.many?
    scope_to_project(@project)
  end

  def requested_project
    Project.find_from_param!(params[:project]) if params[:project].present?
  end

  def set_tile
    @tile = Tile.find_by_hashid!(params.expect(:tile).upcase) if params[:tile].present?
  end

  def set_price
    @price = Price.find_by_hashid!(params.expect(:price).upcase) if params[:price].present?
  end

  def set_redemption_mode
    @redemption_mode = params[:redemption_mode] if params[:redemption_mode].present?

    raise "Invalid redemption mode: #{@redemption_mode}" if [nil, CheckoutService::REDEMPTION_MODE_SELF, CheckoutService::REDEMPTION_MODE_GIFT].exclude?(@redemption_mode)
  end

  # An unknown code is warned about but doesn't stop the checkout
  def set_promo_code
    return if params[:code].blank?

    @promo_code = PromoCode.find_by(code: params[:code])
    add_checkout_warning("We couldn't find the code '#{params[:code]}', so it hasn't been applied.") if @promo_code.nil?
  end

  def retrieve_authorised_checkout_session
    Stripe::Checkout::Session.retrieve(params[:session_id]).tap do |session|
      unless current_user.stripe_customer_id == session.customer
        raise "Customer mismatch for User##{current_user.hashid}; user_cust=#{current_user.stripe_customer_id}; session_cust=#{session.customer} (session_id=#{session.id})"
      end
    end
  end

  def after_subscription_success_location
    # If already (immediately) redeemed, redirect to tile (or project)
    return (@subscription.tile.present? ? tile_path(@subscription.tile) : project_path(@subscription.project)) if @subscription.redeemed?

    # ... otherwise show the subscription, where user can choose what to do next (i.e. redeem or gift)
    subscription_path(@subscription)
  end
end
