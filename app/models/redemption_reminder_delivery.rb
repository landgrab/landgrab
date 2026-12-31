# frozen_string_literal: true

# One redemption reminder email to one user. The subscription is its deliverable, and its reminder days count
# from when the subscription was created.
class RedemptionReminderDelivery < EmailDelivery
  include ReminderDelivery

  alias subscription deliverable

  def mail
    RedemptionReminderMailer.with(subscription:).reminder
  end

  # The reminder is queued ahead of sending, so check it is still wanted when its turn comes
  def skip_reason
    if subscription.nil? then 'The subscription no longer exists'
    elsif !subscription.usable_stripe_status? then 'The subscription is no longer usable'
    elsif subscription.redeemed? then 'The subscription has already been redeemed'
    elsif subscription.gift_invite_addressed? then 'The subscription has been sent as a gift'
    elsif subscription.subscriber_id != user_id then 'The subscription has a different subscriber now'
    elsif !subscription.project.sending_redemption_reminders? then 'The project no longer sends redemption reminders'
    end
  end
end
