# frozen_string_literal: true

module EmailDeliveriesHelper
  def render_delivery_status(delivery)
    if delivery.sent? then tag.span('SENT', class: 'badge bg-success')
    elsif delivery.failed? then tag.span('FAILED', class: 'badge bg-danger')
    else tag.span('PENDING', class: 'badge bg-warning text-dark')
    end
  end

  # A link to what the email was sent for, mostly without loading it: the id is encoded to the form used in URLs.
  # An invite has no page of its own, so it is loaded to link to its subscription; preload :deliverable for lists.
  def link_to_deliverable(delivery, text)
    case delivery.deliverable_type
    when 'Bulletin' then link_to text, admin_bulletin_path(Bulletin.encode_id(delivery.deliverable_id))
    when 'Subscription' then link_to text, admin_subscription_path(Subscription.encode_id(delivery.deliverable_id))
    when 'RedemptionInvite' then link_to_invite_subscription(delivery.deliverable, text)
    else text
    end
  end

  private

  def link_to_invite_subscription(invite, text)
    return text unless invite

    link_to text, admin_subscription_path(Subscription.encode_id(invite.subscription_id))
  end
end
