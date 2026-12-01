# frozen_string_literal: true

class TileReminderMailer < ApplicationMailer
  helper :email

  layout 'bulletin_mailer'

  # TileReminderMailer.with(subscription:).reminder
  def reminder
    @subscription = params.fetch(:subscription)
    @redeemer = @subscription.redeemer
    @project = @subscription.project

    mail(to: @redeemer.email, subject: @project.tile_reminder_subject)
  end
end
