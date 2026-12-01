# frozen_string_literal: true

# One bulletin's email to one user; the bulletin is its deliverable.
class BulletinDelivery < EmailDelivery
  alias bulletin deliverable

  def mail
    BulletinMailer.with(bulletin:, user:).bulletin
  end

  def skip_reason
    'The user unsubscribed before this was sent' unless user.bulletin_emails?
  end
end
