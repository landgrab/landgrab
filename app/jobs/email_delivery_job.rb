# frozen_string_literal: true

# Sends one email delivery. It tries once: a failure is recorded on the delivery for an admin to see,
# and never raised, so one bad address can't hold up the rest. Safe to run twice, because it skips
# deliveries already sent.
class EmailDeliveryJob < ApplicationJob
  queue_as :default

  def perform(delivery)
    delivery.with_lock do
      next unless delivery.pending?

      send_email(delivery)
    end
  end

  private

  def send_email(delivery)
    recipient_email = delivery.recipient_email
    return record_failure(delivery, 'The user no longer exists') if recipient_email.nil?

    skip_reason = delivery.skip_reason
    return record_failure(delivery, skip_reason) if skip_reason

    message = delivery.mail
    message.deliver_now

    # The address is whatever the recipient has now, which is where it was sent
    delivery.update!(email: recipient_email, subject: message.subject, sent_at: Time.zone.now)
  rescue StandardError => e
    Rails.error.report(e, handled: true)
    record_failure(delivery, "#{e.class}: #{e.message}")
  end

  def record_failure(delivery, message)
    delivery.update!(failed_at: Time.zone.now, error: message)
  end
end
