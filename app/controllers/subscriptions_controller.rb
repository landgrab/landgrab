# frozen_string_literal: true

class SubscriptionsController < ApplicationController
  include SubscriptionRedemptionGuard

  RESUME_FAILED_MESSAGE = "We couldn't resume your subscription. Please add a valid payment method and try again."

  skip_before_action :authenticate_user!, only: %i[index]

  before_action :set_subscription, only: %i[cancel redeem_own show resume]

  def index
    @public_projects = Project.publicly_listed.order(:title)
    @selected_project = Project.chosen_from_public(params[:project])
    scope_to_project(@selected_project)
    log_event_mixpanel('Subscriptions: Index', { authed: user_signed_in?, project: @selected_project&.hashid })
    @subscriptions_by_project = user_signed_in? ? current_user.subscriptions_by_project : {}
  end

  def show
    log_event_mixpanel('Subscriptions: Show')
  end

  def redeem_own
    return if redirect_if_already_redeemed(@subscription)

    log_event_mixpanel('Subscriptions: Redeem Own Subscription')

    @subscription.update!(redeemer: current_user)
    redirect_to @subscription, flash: { notice: "Great; we've redeemed the subscription against your account." }
  end

  def choose_tile
    # Deliberately not scoped to current_user.associated_subscriptions (unlike set_subscription): users
    # unrelated to the subscription get the "only your own subscriptions" message rather than a 404.
    @subscription = Subscription.find_by_hashid!(params[:id])
    scope_to_project(@subscription.project)

    log_event_mixpanel('Subscriptions: Choose Tile')
    @tile = Tile.find_by_hashid!(params[:tile_hashid])

    redirect_back_or_to(tile_path(@tile), flash: apply_tile_choice)
  end

  def manage_billing
    args = { flow_data: { type: :payment_method_update } }
    # Return to the subscription (rather than the list) when the request came from its page
    if params[:subscription_id].present?
      subscription = current_user.associated_subscriptions.find_by_hashid!(params[:subscription_id])
      args[:return_url] = subscription_url(subscription)
    end

    redirect_to_billing_portal_session(args)
  end

  # Resumes a subscription paused at the end of a card-free trial; the subscriber should
  # have added a payment method first. See https://docs.stripe.com/billing/subscriptions/trials/free-trials#resume-a-paused-subscription
  def resume
    log_event_mixpanel('Subscriptions: Resume')

    return redirect_to @subscription, flash: { danger: 'Only the subscriber can resume this subscription' } unless @subscription.subscribed_by?(current_user)
    return redirect_to @subscription, flash: { notice: 'This subscription is not paused' } unless @subscription.stripe_status_paused?

    resume_stripe_subscription
  end

  def cancel
    return redirect_to @subscription, flash: { danger: 'Only the subscriber can cancel this subscription' } unless @subscription.subscribed_by?(current_user)
    return redirect_to @subscription, flash: { notice: "This subscription can't be cancelled here" } unless @subscription.cancellable?

    redirect_to_billing_portal_session(
      flow_data: {
        type: :subscription_cancel,
        subscription_cancel: {
          subscription: @subscription.stripe_id
        }
      }
    )
  end

  private

  def set_subscription
    @subscription = current_user.associated_subscriptions.find_by_hashid!(params[:id])
    scope_to_project(@subscription.project)
  end

  def resume_stripe_subscription
    # Starts a new billing period now, so Stripe invoices (and charges the default payment method) immediately
    Stripe::Subscription.resume(@subscription.stripe_id, billing_cycle_anchor: 'now')
    @subscription = StripeSubscriptionCreateOrRefreshJob.perform_now(@subscription.stripe_id)

    # past_due is usable, but here it means the charge for the new billing period failed
    if @subscription.stripe_status_active? || @subscription.stripe_status_trialing?
      redirect_to @subscription, flash: { success: 'Your subscription has been resumed!' }
    else
      redirect_to @subscription, flash: { danger: RESUME_FAILED_MESSAGE }
    end
  rescue Stripe::CardError, Stripe::InvalidRequestError => e
    log_error("Resume subscription error for #{@subscription.stripe_id}: #{e.message}")
    redirect_to @subscription, flash: { danger: RESUME_FAILED_MESSAGE }
  end

  def redirect_to_billing_portal_session(extra_args)
    args = {
      customer: current_user.stripe_customer_id,
      # Return URL where the customer will be redirected after they are done managing their billing
      return_url: subscriptions_url
    }.merge(extra_args)

    # Docs: https://docs.stripe.com/api/customer_portal/sessions/create
    redirect_to Stripe::BillingPortal::Session.create(args).url,
                status: :see_other,
                allow_other_host: true
  end

  def apply_tile_choice
    if @tile.unavailable?
      return { notice: "All good; you've already chosen this tile!" } if @tile.redeemed_by?(current_user)

      return { danger: 'Sorry, this tile is unavailable' }
    end

    return { danger: 'Sorry, you can only choose tiles for your own subscriptions' } unless @subscription.redeemed_by?(current_user)

    return { danger: 'Sorry, this tile is in a different project to your subscription' } unless @tile.project.nil? || @tile.project == @subscription.project

    return { danger: "A tile has already been chosen for this subscription: ///#{@subscription.tile.w3w}" } if @subscription.tile.present?

    @subscription.update!(tile: @tile)
    { notice: "Congratulations! You've chosen this tile!" }
  end
end
