# frozen_string_literal: true

class RedemptionInvitesController < ApplicationController
  include SubscriptionRedemptionGuard
  include RedemptionInviteEmailing

  skip_before_action :authenticate_user!, only: %i[redeem]
  before_action :set_redemption_invite, only: %i[update redeem]

  def create
    @redemption_invite = RedemptionInvite.new(redemption_invite_params_for_create)

    # Checked before validating, so the validation messages can't reveal anything about someone else's subscription
    return render_not_found unless user_owns_subscription?

    if @redemption_invite.invalid?
      redirect_back_or_to(subscriptions_path, flash: { danger: @redemption_invite.errors.full_messages.join(', ') })
      return
    end

    # The page may be out of date, e.g. the subscription was redeemed in another tab
    return redirect_to subscription_path(@redemption_invite.subscription), flash: { danger: ALREADY_REDEEMED_MESSAGE } if @redemption_invite.subscription.redeemed?

    @redemption_invite.save!

    queue_redemption_invite_email if @redemption_invite.recipient_email.present?

    redirect_to subscription_path(@redemption_invite.subscription),
                notice: 'Invite successfully created.'
  end

  def update
    return render_not_found unless user_owns_subscription?

    return redirect_to subscription_path(@redemption_invite.subscription), flash: { danger: ALREADY_REDEEMED_MESSAGE } if @redemption_invite.subscription.redeemed?

    @redemption_invite.assign_attributes(redemption_invite_params_for_update)

    if attempting_frequent_email_change?
      return redirect_back_or_to(subscription_path(@redemption_invite.subscription),
                                 flash: { danger: 'Please wait at least 2 hours before sending to a new email address. You can set it as blank for now if needed.' })
    end

    if @redemption_invite.save
      notice_message = reset_token_and_send_email_if_changed

      redirect_to subscription_path(@redemption_invite.subscription),
                  notice: notice_message
    else
      redirect_back_or_to(subscription_path(@redemption_invite.subscription), flash: { danger: @redemption_invite.errors.full_messages.join(', ') })
    end
  end

  def redeem
    valid_token = @redemption_invite.verify_token(params[:token])
    unless user_signed_in?
      # Only pre-fill registration form from a valid invite
      prefill_params = { first_name: @redemption_invite.recipient_name, email: @redemption_invite.recipient_email } if valid_token
      return redirect_to new_user_registration_path(prefill_params), flash: unauthenticated_redeem_flash(valid_token)
    end

    @subscription = @redemption_invite.subscription

    unless valid_token
      return redirect_to support_path,
                         flash: { danger: "That link doesn't look quite right; please contact us." }
    end

    return if redirect_if_already_redeemed(@subscription)

    return redirect_to @subscription, flash: { notice: 'This link is for sharing, not for clicking yourself!' } if @subscription.subscribed_by?(current_user)

    log_event_mixpanel('Redemption Invite: Redeem')

    @subscription.update!(redeemer: current_user)
    assign_referrer_from_subscriber

    redirect_to @subscription, flash: { notice: "Great; you've redeemed this subscription!" }
  end

  private

  def redemption_invite_params_for_update
    params.expect(redemption_invite: %i[recipient_name recipient_email])
  end

  def redemption_invite_params_for_create
    params.expect(redemption_invite: %i[subscription_id recipient_name recipient_email]).tap do |tmp|
      tmp[:subscription_id] = Subscription.decode_id(tmp[:subscription_id])
    end
  end

  def set_redemption_invite
    @redemption_invite = RedemptionInvite.find_by_hashid!(params[:id])
  end

  def unauthenticated_redeem_flash(valid_token)
    return { notice: 'Please register in order to redeem an invite/gift' } if valid_token

    { danger: "That link doesn't look quite right, so we couldn't match it to an invite/gift. Please check you copied the whole link, or contact us." }
  end

  def user_owns_subscription?
    @redemption_invite.subscription&.subscribed_by?(current_user) || false
  end

  def assign_referrer_from_subscriber
    current_user.update!(referrer: @subscription.subscriber) if current_user.referrer.nil?
  end

  def attempting_frequent_email_change?
    return false unless @redemption_invite.will_save_change_to_recipient_email?

    # It's fine to update once after initial creation
    return false if @redemption_invite.created_at == @redemption_invite.updated_at

    # It's fine to update again after some time has passed
    return false if @redemption_invite.updated_at < 2.hours.ago

    # It's also fine to update if the email is being wiped (or was already blank)
    return false if @redemption_invite.recipient_email.blank?

    true
  end
end
