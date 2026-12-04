# frozen_string_literal: true

# Shared handling for redeeming a subscription that has already been redeemed
module SubscriptionRedemptionGuard
  extend ActiveSupport::Concern

  ALREADY_LINKED_MESSAGE = 'This subscription is already linked to your account'
  ALREADY_CONNECTED_ELSEWHERE_MESSAGE = 'Oh! This subscription is already connected to a different account. Have you got two accounts? Please reach out to us and we can help.'

  private

  # Redirects (returning truthy) when the subscription has already been redeemed, by this user or another
  def redirect_if_already_redeemed(subscription)
    return unless subscription.redeemed?

    if subscription.redeemed_by?(current_user)
      redirect_to subscription, flash: { notice: ALREADY_LINKED_MESSAGE }
    else
      redirect_to support_path, flash: { danger: ALREADY_CONNECTED_ELSEWHERE_MESSAGE }
    end
  end
end
