# frozen_string_literal: true

# Run daily. Queues a redemption reminder for each subscriber whose subscription still has no redeemer a
# fixed number of days after it was created. Each reminder is recorded as a delivery, so a subscriber is
# never sent the same reminder twice, nor an earlier reminder after a later one.
#
# A reminder is only queued within CATCH_UP_DAYS of becoming due, so a missed run is made up for the next
# day but old subscriptions aren't reminded long after the fact.
class RedemptionReminderJob < ApplicationJob
  queue_as :default

  REMINDER_DAYS = [3, 10, 30].freeze
  CATCH_UP_DAYS = 3

  def perform
    deliveries = REMINDER_DAYS.flat_map { |days| create_deliveries(days) }

    ActiveJob.perform_all_later(deliveries.map { |delivery| EmailDeliveryJob.new(delivery) })
  end

  private

  def create_deliveries(days)
    due_subscriptions(days).map do |subscription|
      subscription.redemption_reminder_deliveries.create!(user: subscription.subscriber, metadata: { reminder_days: days })
    end
  end

  def due_subscriptions(days)
    # The reminder windows don't overlap, so a subscription is due for at most one of them
    due_from = (days + CATCH_UP_DAYS).days.ago
    due_until = days.days.ago

    Subscription.awaiting_redemption
                .where(project_id: Project.sending_redemption_reminders.select(:id))
                .where(created_at: (due_from..due_until))
                .where.not(id: RedemptionReminderDelivery.for_reminder_days_or_later(days).select(:deliverable_id))
                .includes(:subscriber)
  end
end
