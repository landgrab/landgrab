# frozen_string_literal: true

# Follows a trial referral link at checkout (see "Trial referral" in GLOSSARY.md): whatever checks out is kept,
# and what doesn't is warned about rather than blocking the checkout. A free trial can only be had once, so a
# returning user pays the full price.
module TrialReferralCheckout
  extend ActiveSupport::Concern

  private

  # Run as a before_action after the promo code has been found

  def apply_trial_referral
    return unless user_signed_in?

    referral = TrialReferral.from_params(referrer_token: params[:referrer], promo_code: @promo_code, user: current_user)
    referral.warnings.each { |warning| add_checkout_warning(warning) }
    refer_user(referral.referrer)

    @trial_referrer = referral.referrer if free_trial_available?
  end

  def refer_user(referrer)
    current_user.update!(referrer:) if referrer && current_user.referrer.nil?
  end

  # Drops a free-trial code the user can no longer use, leaving a full-price checkout
  def free_trial_available?
    return false unless @promo_code&.free_trial?
    return true unless current_user.used_free_trial?

    add_checkout_warning("You've already used a free trial, so this checkout is at the full price.")
    @promo_code = nil
    false
  end

  def add_checkout_warning(message)
    flash.now[:warning] = [flash.now[:warning], message].compact.join(' ')
  end
end
