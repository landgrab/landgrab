# frozen_string_literal: true

module EmailDeliveriesHelper
  def render_delivery_status(delivery)
    if delivery.sent? then tag.span('SENT', class: 'badge bg-success')
    elsif delivery.failed? then tag.span('FAILED', class: 'badge bg-danger')
    else tag.span('PENDING', class: 'badge bg-warning text-dark')
    end
  end

  # A link to what the email was sent for, without loading it: the id is encoded to the form used in URLs
  def link_to_deliverable(delivery, text)
    case delivery.deliverable_type
    when 'Bulletin' then link_to text, admin_bulletin_path(Bulletin.encode_id(delivery.deliverable_id))
    when 'Subscription' then link_to text, admin_subscription_path(Subscription.encode_id(delivery.deliverable_id))
    else text
    end
  end
end
