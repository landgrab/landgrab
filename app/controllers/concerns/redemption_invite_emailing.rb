# frozen_string_literal: true

# Shared by the customer and admin controllers: emailing a redemption invite, and what an edit to its recipient does.
module RedemptionInviteEmailing
  extend ActiveSupport::Concern

  ALREADY_REDEEMED_MESSAGE = "This subscription has already been redeemed, so its invite can't be created or changed."

  private

  def queue_redemption_invite_email
    delivery = @redemption_invite.deliveries.create!(email: @redemption_invite.recipient_email)
    EmailDeliveryJob.perform_later(delivery)
  end

  # Changing the email makes the old link stop working and emails the new address; returns the notice to show
  def reset_token_and_send_email_if_changed
    notice_message = 'Invitation updated'
    return "#{notice_message} (but no email sent as email was not updated)." unless @redemption_invite.previous_changes.key?(:recipient_email)

    notice_message += ', links reset'
    @redemption_invite.reset_token
    @redemption_invite.save!

    return "#{notice_message} (but no email sent as email was wiped)." if @redemption_invite.recipient_email.blank?

    queue_redemption_invite_email
    "#{notice_message} and new invitation email sent."
  end
end
