# frozen_string_literal: true

class RedemptionReminderMailer < ApplicationMailer
  helper :email

  layout 'bulletin_mailer'

  # RedemptionReminderMailer.with(subscription:).reminder
  def reminder
    @subscription = params.fetch(:subscription)
    @subscriber = @subscription.subscriber
    @project = @subscription.project

    mail(to: @subscriber.email, subject: @project.redemption_reminder_subject)
  end
end
