# frozen_string_literal: true

# One redemption invite email to the gift recipient. The invite is its deliverable. The recipient is
# usually not a user yet, so there is no user; `email` is the address it was queued for.
class RedemptionInviteDelivery < EmailDelivery
  alias redemption_invite deliverable

  def mail
    RedemptionInviteMailer.invite(redemption_invite)
  end

  def recipient_email
    email
  end

  def to_user?
    false
  end

  # The invite is queued ahead of sending, so check it is still wanted when its turn comes
  def skip_reason
    if redemption_invite.nil? then 'The invite no longer exists'
    elsif redemption_invite.recipient_email != email then 'The invite has since been sent to a different email'
    elsif redemption_invite.subscription.subscriber.nil? then 'The subscription has no subscriber to send the gift from'
    elsif !redemption_invite.subscription.usable_stripe_status? then 'The subscription is no longer usable'
    end
  end
end
