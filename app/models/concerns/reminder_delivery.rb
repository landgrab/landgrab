# frozen_string_literal: true

# A reminder email sent some days after something happened. metadata['reminder_days'] is which reminder it
# was: how many days after that it was due.
module ReminderDelivery
  extend ActiveSupport::Concern

  included do
    # Deliveries of this reminder, or of a later one, which make this reminder no longer due. A delivery whose
    # subscription has been deleted is left out: its NULL deliverable_id would make a NOT IN match nothing at all.
    scope :for_reminder_days_or_later, lambda { |days|
      where.not(deliverable_id: nil).where("(email_deliveries.metadata->>'reminder_days')::integer >= ?", days)
    }
  end

  def reminder_days
    metadata['reminder_days']
  end
end
