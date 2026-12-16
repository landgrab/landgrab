# frozen_string_literal: true

# The one subscription confirmation email to a subscription's subscriber. The subscription is its deliverable.
class SubscriptionConfirmationDelivery < EmailDelivery
  # Gives the subscriber time to choose a tile, so the email can say what is left to do
  SEND_DELAY = 30.minutes

  class << self
    # Records the confirmation for a newly created subscription and queues it to send after SEND_DELAY, if the
    # subscription's project sends confirmations. Call it once, when the subscription is created.
    def queue_for(subscription)
      return unless subscription.project.sending_subscription_confirmations? && subscription.subscriber

      delivery = create!(deliverable: subscription, user: subscription.subscriber)
      EmailDeliveryJob.set(wait: SEND_DELAY).perform_later(delivery)
    end
  end

  alias subscription deliverable

  def mail
    SubscriptionConfirmationMailer.with(subscription:).confirmation
  end

  # The confirmation is queued ahead of sending, so check it is still wanted when its turn comes
  def skip_reason
    if subscription.nil? then 'The subscription no longer exists'
    elsif !subscription.usable_stripe_status? then 'The subscription is no longer usable'
    elsif subscription.subscriber_id != user_id then 'The subscription has a different subscriber now'
    elsif !subscription.project.sending_subscription_confirmations? then 'The project no longer sends subscription confirmations'
    end
  end
end
