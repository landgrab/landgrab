# frozen_string_literal: true

# One tile reminder email to one user. The subscription is its deliverable, and its reminder days count
# from when the user became the redeemer.
class TileReminderDelivery < EmailDelivery
  include ReminderDelivery

  alias subscription deliverable

  def mail
    TileReminderMailer.with(subscription:).reminder
  end

  # The reminder is queued ahead of sending, so check it is still wanted when its turn comes
  def skip_reason
    if subscription.nil? then 'The subscription no longer exists'
    elsif !subscription.usable_stripe_status? then 'The subscription is no longer usable'
    elsif subscription.tile_id.present? then 'A tile has already been chosen'
    elsif subscription.redeemer_id != user_id then 'The subscription has a different redeemer now'
    elsif !subscription.project.sending_tile_reminders? then 'The project no longer sends tile reminders'
    end
  end
end
