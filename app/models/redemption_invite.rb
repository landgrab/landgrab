# frozen_string_literal: true

class RedemptionInvite < ApplicationRecord
  belongs_to :subscription
  has_many :deliveries, as: :deliverable, class_name: 'RedemptionInviteDelivery', dependent: :nullify, inverse_of: :deliverable

  validates :recipient_name, length: { maximum: 255 }
  validates :recipient_email, email: true, length: { maximum: 255 }, allow_blank: true
  validates :token, presence: true
  validates :subscription_id, uniqueness: { message: 'already has an invite' }

  auto_strip_attributes :recipient_name, :recipient_email, squish: true

  before_validation :populate_token

  def populate_token
    reset_token if token.nil?
  end

  def reset_token
    self.token = SecureRandom.base36
  end

  def verify_token(provided_token)
    provided_token.present? && ActiveSupport::SecurityUtils.secure_compare(token, provided_token)
  end
end
