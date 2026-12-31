# frozen_string_literal: true

class User < ApplicationRecord # rubocop:disable Metrics/ClassLength
  include UserAdminFilterable
  include UsernameLookup
  include FreeTrialUser

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :omniauthable, omniauth_providers: %i[google_oauth2 linkedin]

  belongs_to :team, optional: true
  belongs_to :referrer, class_name: 'User', optional: true
  has_many :referees, class_name: 'User', foreign_key: 'referrer_id', inverse_of: :referrer, dependent: :nullify

  has_many :subscriptions_subscribed, class_name: 'Subscription', foreign_key: 'subscriber_id', inverse_of: :subscriber, dependent: :restrict_with_exception
  has_many :subscriptions_redeemed, class_name: 'Subscription', foreign_key: 'redeemer_id', inverse_of: :redeemer, dependent: :restrict_with_exception
  has_many :posts_authored, class_name: 'Post', foreign_key: 'author_id', inverse_of: :author, dependent: :restrict_with_exception
  has_many :post_views, class_name: 'PostView', inverse_of: :user, dependent: :destroy
  has_many :bulletins_authored, class_name: 'Bulletin', foreign_key: 'author_id', inverse_of: :author, dependent: :restrict_with_exception
  has_many :auth_identities, dependent: :destroy
  has_many :email_deliveries, dependent: :nullify
  has_many :comments_authored, class_name: 'Comment', inverse_of: :author, dependent: :restrict_with_exception

  # Signed token for the one-click bulletin unsubscribe link, valid without logging in
  generates_token_for :bulletin_unsubscribe

  validates :first_name, :last_name, length: { maximum: 255 }
  validates :stripe_customer_id, allow_blank: true,
                                 format: { with: /\Acus_[0-9a-zA-Z]+\z/, message: 'must start with cus_' },
                                 uniqueness: true
  validates :username, allow_blank: true,
                       uniqueness: { case_sensitive: false },
                       length: { minimum: 3, maximum: 30 },
                       format: { with: /\A[a-zA-Z0-9_]+\z/, message: 'can only contain letters, numbers, and underscores' }
  validates :website_url, allow_blank: true, url: true
  validates :website_title, length: { maximum: 255 }

  before_create :normalize_names
  before_create :generate_referral_token

  auto_strip_attributes :first_name, :last_name, :username, :website_url, :website_title, squish: true

  def website_link_title
    website_title.presence || 'Personal website'
  end

  def full_name
    [first_name, last_name].join(' ')
  end

  def display_name
    first_name.presence || email.split('@').first
  end

  def subscription_for_project(project)
    subscriptions_for_project(project).first
  end

  def subscriptions_for_project(project)
    return Subscription.none if project.nil?

    usable_subscriptions_in_plots(project.plots.ids)
  end

  def subscription_for_plot(plot)
    subscriptions_for_plot(plot).first
  end

  def subscriptions_for_plot(plot)
    return Subscription.none if plot.nil?

    usable_subscriptions_in_plots(plot.id)
  end

  def associated_subscriptions
    Subscription.where(subscriber_id: id).or(Subscription.where(redeemer_id: id))
  end

  # Alphabetical by project title, newest subscription first within each
  def subscriptions_by_project
    associated_subscriptions
      .includes(:redeemer, :project, tile: :plot)
      .order(id: :desc)
      .group_by(&:project)
      .sort_by { |project, _| project.title.downcase }
      .to_h
  end

  def subscribed_to_project?(project)
    associated_subscriptions.where(project:).any?(&:usable_stripe_status?)
  end

  def subscriptions_without_tile
    subscriptions_redeemed.usable.where.missing(:tile)
  end

  # Only a subscription in the same project can choose one of its tiles
  def subscriptions_without_tile_in(project)
    subscriptions_without_tile.where(project:)
  end

  def viewed_post_ids
    post_views.distinct.pluck(:post_id)
  end

  private

  def usable_subscriptions_in_plots(plot_ids)
    associated_subscriptions
      .usable
      .joins(:tile).includes(tile: :plot)
      .where(tiles: { plot_id: plot_ids })
      .order(id: :desc)
  end

  def generate_referral_token
    loop do
      token = SecureRandom.base36(12)
      unless User.exists?(referral_token: token)
        self.referral_token = token
        break
      end
    end
  end

  def normalize_names
    # Normalize names that are all lowercase or all uppercase (e.g., 'john' or 'JOHN' -> 'John')
    # Don't touch names with mixed case (e.g., 'de Santos')
    self.first_name = normalize_name(first_name)
    self.last_name = normalize_name(last_name)
  end

  def normalize_name(name)
    return name if name.blank?

    return name unless name == name.downcase || name == name.upcase

    # Capitalise each word and hyphenated part, not just the first
    name.downcase.gsub(/(?<=\A|[\s-])\p{L}/, &:upcase)
  end
end
