# frozen_string_literal: true

# The record of one email to one recipient, whatever kind of email it is (see the subclasses). The recipient is
# normally a user, kept as a nullable reference so the record of what was sent survives the user's account being
# deleted; `email` is the address it actually went to. `deliverable` is what the email was sent for, and `metadata` holds
# anything else specific to the kind of email.
#
# Subclasses define #mail, and may define #skip_reason.
class EmailDelivery < ApplicationRecord
  belongs_to :user, optional: true
  belongs_to :deliverable, polymorphic: true, optional: true

  scope :sent, -> { where.not(sent_at: nil) }
  scope :failed, -> { where.not(failed_at: nil) }
  scope :pending, -> { where(sent_at: nil, failed_at: nil) }

  # The email to send, as an ActionMailer::MessageDelivery
  def mail
    raise NotImplementedError, "#{self.class} must define #mail"
  end

  # Why this email should no longer be sent, or nil if it should be
  def skip_reason
    nil
  end

  # The address to send to: the user's, unless the kind of email goes to someone who isn't a user
  def recipient_email
    user&.email
  end

  # Whether the email is to a user, rather than to someone who may not have registered
  def to_user?
    true
  end

  def sent?
    sent_at.present?
  end

  def failed?
    failed_at.present?
  end

  def pending?
    !sent? && !failed?
  end
end
