# frozen_string_literal: true

# Reminds each redeemer who still hasn't chosen a tile, counting from when they became the redeemer (see
# ReminderJob). The catch-up window also means nobody is reminded just because redeemed_at has been back-filled.
class TileReminderJob < ReminderJob
  private

  def due_subscriptions(days, due_window)
    Subscription.awaiting_tile
                .where(project_id: Project.sending_tile_reminders.select(:id))
                .where(redeemed_at: due_window)
                .where.not(id: TileReminderDelivery.for_reminder_days_or_later(days).select(:deliverable_id))
                .includes(:redeemer)
  end

  def create_delivery(subscription, days)
    subscription.tile_reminder_deliveries.create!(user: subscription.redeemer, metadata: { reminder_days: days })
  end
end
