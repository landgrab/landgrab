# frozen_string_literal: true

# Run daily. Emails redeemers who still haven't chosen a tile a fixed number of days after they became
# the redeemer. Nothing records what has been sent: each run only matches those whose redeemed_at falls in
# the one-day window ending that many days ago, so a skipped day skips that reminder and a repeat run on
# the same day would send duplicates.
class TileReminderJob < ApplicationJob
  queue_as :default

  REMINDER_DAYS = [3, 10, 30].freeze

  def perform
    REMINDER_DAYS.each do |days|
      due_subscriptions(days).find_each do |subscription|
        TileReminderMailer.with(subscription:).reminder.deliver_later
      end
    end
  end

  private

  def due_subscriptions(days)
    Subscription.awaiting_tile
                .where(project_id: Project.sending_tile_reminders.select(:id))
                .where(redeemed_at: (days + 1).days.ago...days.days.ago)
                .includes(:redeemer, :project)
  end
end
