# frozen_string_literal: true

# Run daily. Queues a reminder email for each subscription still waiting on someone a fixed number of days after
# something happened to it. Each reminder is recorded as a delivery, so nobody is sent the same reminder twice,
# nor an earlier reminder after a later one.
#
# A reminder is only queued within CATCH_UP_DAYS of becoming due, so a missed run is made up for the next
# day but old subscriptions aren't reminded long after the fact.
#
# A subclass says which subscriptions are waiting and how a delivery to one is recorded.
class ReminderJob < ApplicationJob
  queue_as :default

  REMINDER_DAYS = [3, 10, 30].freeze
  CATCH_UP_DAYS = 3

  def perform
    deliveries = REMINDER_DAYS.flat_map { |days| create_deliveries(days) }

    ActiveJob.perform_all_later(deliveries.map { |delivery| EmailDeliveryJob.new(delivery) })
  end

  private

  def create_deliveries(days)
    # The reminder windows don't overlap, so a subscription is due for at most one of them
    due_window = (days + CATCH_UP_DAYS).days.ago..days.days.ago

    due_subscriptions(days, due_window).map { |subscription| create_delivery(subscription, days) }
  end

  # The subscriptions whose wait began within due_window and haven't had this reminder, or a later one
  def due_subscriptions(days, due_window)
    raise NotImplementedError
  end

  def create_delivery(subscription, days)
    raise NotImplementedError
  end
end
