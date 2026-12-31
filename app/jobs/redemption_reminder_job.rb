# frozen_string_literal: true

# Reminds each subscriber whose subscription still has no redeemer and hasn't been sent as a gift, counting from
# when it was created (see ReminderJob).
class RedemptionReminderJob < ReminderJob
  private

  def due_subscriptions(days, due_window)
    Subscription.awaiting_redemption
                .where(project_id: Project.sending_redemption_reminders.select(:id))
                .where.not(id: RedemptionInvite.where.not(recipient_email: nil).select(:subscription_id))
                .where(created_at: due_window)
                .where.not(id: RedemptionReminderDelivery.for_reminder_days_or_later(days).select(:deliverable_id))
                .includes(:subscriber)
  end

  def create_delivery(subscription, days)
    subscription.redemption_reminder_deliveries.create!(user: subscription.subscriber, metadata: { reminder_days: days })
  end
end
