# frozen_string_literal: true

# One redemption reminder email to one user. The subscription is its deliverable, and metadata['reminder_days']
# is which reminder it was: how many days after the subscription was created it was due.
class RedemptionReminderDelivery < EmailDelivery
  # Deliveries of this reminder, or of a later one, which make this reminder no longer due
  scope :for_reminder_days_or_later, ->(days) { where("(email_deliveries.metadata->>'reminder_days')::integer >= ?", days) }

  alias subscription deliverable

  def reminder_days
    metadata['reminder_days']
  end

  def mail
    RedemptionReminderMailer.with(subscription:).reminder
  end

  # The reminder is queued ahead of sending, so check it is still wanted when its turn comes
  def skip_reason
    if subscription.nil? then 'The subscription no longer exists'
    elsif !subscription.usable_stripe_status? then 'The subscription is no longer usable'
    elsif subscription.redeemed? then 'The subscription has already been redeemed'
    elsif subscription.subscriber_id != user_id then 'The subscription has a different subscriber now'
    elsif !subscription.project.sending_redemption_reminders? then 'The project no longer sends redemption reminders'
    end
  end
end
