# frozen_string_literal: true

# Scopes backing the filters on the admin users index
module UserAdminFilterable
  extend ActiveSupport::Concern

  included do
    scope :with_first_name, ->(value) { where('users.first_name ILIKE ?', contains_pattern(value)) }
    scope :with_last_name, ->(value) { where('users.last_name ILIKE ?', contains_pattern(value)) }
    scope :with_email, ->(value) { where('users.email ILIKE ?', contains_pattern(value)) }
    scope :with_stripe_customer_id, ->(value) { where(users: { stripe_customer_id: value }) }
    scope :with_team, ->(team_hashid) { where(team_id: Team.find_by_hashid!(team_hashid).id) }
    scope :with_referrer, ->(referrer_hashid) { where(referrer_id: decode_id(referrer_hashid) || []) }
    scope :can_view_post, ->(post_hashid) { where(id: Post.find_by_hashid!(post_hashid).viewers.select(:id)) }
    scope :redeemed_subscription_to_plot, lambda { |plot_hashids|
      plot_ids = Array(plot_hashids).map { |hashid| Plot.decode_id(hashid) }
      joins(subscriptions_redeemed: { tile: :plot })
        .where(subscriptions_redeemed: { stripe_status: Subscription::USABLE_STRIPE_STATUSES })
        .where(plots: { id: plot_ids })
        .distinct
    }
  end
end
