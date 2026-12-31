# frozen_string_literal: true

class Subscription < ApplicationRecord
  belongs_to :subscriber, class_name: 'User', inverse_of: :subscriptions_subscribed, optional: true
  belongs_to :redeemer, class_name: 'User', inverse_of: :subscriptions_redeemed, optional: true
  belongs_to :tile, optional: true
  belongs_to :trial_referrer, class_name: 'User', inverse_of: :subscriptions_trial_referred, optional: true
  belongs_to :project

  has_one :redemption_invite, dependent: :restrict_with_exception
  has_many :tile_reminder_deliveries, as: :deliverable, class_name: 'TileReminderDelivery', dependent: :nullify, inverse_of: :deliverable
  has_many :redemption_reminder_deliveries, as: :deliverable, class_name: 'RedemptionReminderDelivery', dependent: :nullify, inverse_of: :deliverable
  has_many :subscription_confirmation_deliveries, as: :deliverable, class_name: 'SubscriptionConfirmationDelivery', dependent: :nullify,
                                                  inverse_of: :deliverable

  validates :stripe_id,
            format: { with: /\Asub_[0-9a-zA-Z]+\z/, message: 'must start with sub_' },
            uniqueness: true
  validates :stripe_status, presence: true
  validate :tile_belongs_to_project, if: :will_save_change_to_tile_id?

  # https://stripe.com/docs/api/subscriptions/object#subscription_object-status
  enum :stripe_status,
       { active: 0, past_due: 1, unpaid: 2, canceled: 3, incomplete: 4, incomplete_expired: 5, trialing: 6, paused: 7 },
       prefix: :stripe_status

  enum :recurring_interval, { month: 0, year: 1 }, prefix: :recurring_interval

  # The statuses that entitle the holder to a tile: the single rule behind .usable and #usable_stripe_status?.
  # past_due is included as a grace period while Stripe retries a failed payment.
  USABLE_STRIPE_STATUSES = %w[active trialing past_due].freeze

  scope :usable, -> { where(stripe_status: USABLE_STRIPE_STATUSES) }

  # Usable subscriptions whose redeemer has not yet chosen a tile
  scope :awaiting_tile, -> { usable.where.not(redeemer_id: nil).where(tile_id: nil) }

  # Usable subscriptions paid for by a subscriber but not yet redeemed by anyone
  scope :awaiting_redemption, -> { usable.where.not(subscriber_id: nil).where(redeemer_id: nil) }

  # Usable subscriptions that the user pays for or redeems: the single rule for who may view posts
  scope :viewable_by, ->(user) { usable.where(subscriber_id: user.id).or(usable.where(redeemer_id: user.id)) }

  # Admin filters. A 'BLANK' stripe status matches subscriptions with no status.
  scope :with_stripe_status, lambda { |statuses|
    where(stripe_status: Array(statuses).compact_blank.map { |status| status == 'BLANK' ? nil : stripe_statuses.fetch(status) })
  }
  scope :with_stripe_id, ->(value) { where('stripe_id LIKE ?', contains_pattern(value)) }
  scope :with_project, ->(project_hashid) { where(project_id: Project.decode_id(project_hashid)) }
  scope :with_subscriber, ->(user_hashid) { joins(:subscriber).where(users: { id: User.decode_id(user_hashid) }) }
  scope :with_redeemer, ->(user_hashid) { joins(:redeemer).where(users: { id: User.decode_id(user_hashid) }) }

  # TODO: Migrate to prices table (subscription.price.amount_display)
  monetize :price_pence, as: :price, numericality: { greater_than: 0 }, allow_nil: true

  before_save :sync_redeemed_at, if: :will_save_change_to_redeemer_id?
  before_destroy :wipe_latest_subscription
  after_save :reset_tile_latest_subscription

  EXTERNALLY_PAID_PREFIX = 'sub_externallypaid'

  # Whether the subscription began as a free trial, which stays true after the trial ends
  def free_trial?
    trial_started_at.present?
  end

  # redeemed_at records when the current redeemer took over, so it follows the redeemer: set when one is
  # assigned, wiped when removed. An explicitly assigned value (e.g. a back-fill) is left alone.
  def sync_redeemed_at
    return if will_save_change_to_redeemed_at?

    self.redeemed_at = redeemer_id.present? ? Time.current : nil
  end

  def reset_tile_latest_subscription
    tile&.reset_latest_subscription!
  end

  def wipe_latest_subscription
    return unless tile&.latest_subscription == self

    tile.update!(latest_subscription: nil)
  end

  # A subscription can only take a tile within its own project (an orphaned tile has no project to clash with)
  def tile_belongs_to_project
    return if tile.nil? || tile.project.nil? || tile.project == project

    errors.add(:tile, 'must be in the same project as the subscription')
  end

  def redeemed?
    redeemer_id.present?
  end

  def redeemed_by?(user)
    redeemed? && redeemer == user
  end

  # Whether the subscriber has given an email address to send it to as a gift
  def gift_invite_addressed?
    redemption_invite&.recipient_email.present?
  end

  def subscribed?
    subscriber_id.present?
  end

  def subscribed_by?(user)
    subscribed? && subscriber == user
  end

  # Whether Stripe holds a live subscription to cancel: not one already ended, or one paid for outside Stripe
  def cancellable?
    !stripe_status_canceled? && !stripe_status_incomplete_expired? && !externally_paid?
  end

  def externally_paid?
    stripe_id.to_s.start_with?(EXTERNALLY_PAID_PREFIX)
  end

  def stripe_status_readable
    stripe_status.to_s.humanize.downcase.gsub('canceled', 'cancelled')
  end

  def usable_stripe_status?
    USABLE_STRIPE_STATUSES.include?(stripe_status)
  end

  # Instance form of the .viewable_by scope
  def viewable_by?(user)
    usable_stripe_status? && (subscribed_by?(user) || redeemed_by?(user))
  end

  class << self
    # The users who can view posts through the subscriptions in this relation, as a User relation
    def viewers
      usable_subscriptions = usable
      User.where(id: usable_subscriptions.select(:subscriber_id)).or(User.where(id: usable_subscriptions.select(:redeemer_id)))
    end
  end
end
