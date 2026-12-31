# frozen_string_literal: true

class Tile < ApplicationRecord # rubocop:disable Metrics/ClassLength
  W3W_REGEX = /\A[a-z]+\.[a-z]+\.[a-z]+\z/

  after_initialize :sanitize_w3w

  attr_accessor :map_action, :map_colour, :map_border

  belongs_to :plot, optional: true
  has_many :subscriptions, dependent: :restrict_with_exception

  has_many :previous_subscriptions, ->(tile) { where.not(subscriptions: { id: tile.latest_subscription_id }) }, class_name: 'Subscription', inverse_of: :tile, dependent: :restrict_with_exception
  belongs_to :latest_subscription, class_name: 'Subscription', optional: true
  has_many :post_associations, as: :postable, inverse_of: :postable, dependent: :restrict_with_exception
  has_many :posts, through: :post_associations

  default_scope { order(:id) }

  # A tile is unavailable once it has any latest subscription, whatever its Stripe status (cancelled included);
  # available is the exact complement. Matches #available? / #unavailable? with their default allow_cancelled: false.
  scope :available, -> { where.missing(:latest_subscription) }
  scope :unavailable, -> { joins(:latest_subscription) }
  # Tiles whose latest subscription the user may view (see Subscription.viewable_by)
  scope :viewable_by, ->(user) { unavailable.merge(Subscription.viewable_by(user)) }
  # Up to `limit` tiles picked at random by the database, with their latest subscriptions
  scope :random_sample, ->(limit) { preload(:latest_subscription).reorder(Arel.sql('RANDOM()')).limit(limit) }

  validates :southwest, :northeast, presence: true

  validates :w3w, presence: true, format: { with: W3W_REGEX, message: 'format should be a.b.c' }
  # One square of land must not be sold twice. Only checked on create, so that any duplicates already stored still save.
  validates :w3w, uniqueness: { message: 'already has a tile' }, on: :create # rubocop:disable Rails/UniqueValidationWithoutIndex

  auto_strip_attributes :w3w, squish: true

  delegate :project, to: :plot, allow_nil: true

  def reset_latest_subscription!
    update!(latest_subscription: subscriptions.order(id: :desc).first)
  end

  def to_geojson
    geojson = RGeo::GeoJSON.encode(bounding_box.to_geometry)
    geojson['properties'] = (geojson['properties'] || {}).merge(map_properties)
    geojson.to_json
  end

  def map_properties
    {
      'available' => available?,
      'w3w' => w3w,
      'plot_id' => plot_id,
      'popupContent' => popup_content,
      'action' => map_action,
      'colour' => map_colour || 'pink',
      'border' => map_border,
      'link' => Rails.application.routes.url_helpers.tile_path(self)
    }
  end

  # Mirrors the .available scope, except that an unsaved latest subscription (the 'new' screen) doesn't count, and
  # allow_cancelled: true additionally treats a cancelled latest subscription as available (no scope equivalent).
  def available?(allow_cancelled: false)
    return true if latest_subscription.nil?
    return true if latest_subscription.new_record? # handle display on 'new' screen

    # Anyone else can subscribe once a tile's subscription is cancelled.
    return true if allow_cancelled && latest_subscription.stripe_status_canceled?

    false
  end

  def unavailable?(allow_cancelled: false)
    !available?(allow_cancelled:)
  end

  def popup_content
    return if map_action.nil?

    return "///#{w3w}" if map_action == :w3w

    return popup_content_details if map_action == :view_details

    raise "Unexpected map_action type: '#{map_action}'"
  end

  def popup_content_details
    "///#{w3w}<br><a href=\"#{Rails.application.routes.url_helpers.tile_path(self)}\" target=\"_top\">View tile</a>"
  end

  def w3w_url
    "https://what3words.com/#{w3w}"
  end

  def bounding_box
    RGeo::Cartesian::BoundingBox.create_from_points(southwest, northeast)
  end

  def midpoint
    RGeo::Cartesian::PointImpl.new(RGeo::Cartesian::Factory.new, bounding_box.center_x, bounding_box.center_y)
  end

  def midpoint_geo
    avg_x = (southwest.x + northeast.x) / 2
    avg_y = (southwest.y + northeast.y) / 2

    RGeo::Geographic::SphericalPointImpl.new(RGeo::Geographic.spherical_factory, avg_x, avg_y)
  end

  def within_plot?(plot)
    # Built by the polygon's own factory, as not every geometry backend accepts a point from another
    plot.polygon.contains?(plot.polygon.factory.point(midpoint.x, midpoint.y))
  end

  def populate_coords
    populate_coords_from_w3w_response(W3wApiService.convert_to_coordinates!(w3w))
  end

  def populate_coords_from_w3w_response(w3w_response)
    square = w3w_response.fetch('square')
    sw = square.fetch('southwest')
    ne = square.fetch('northeast')

    self.southwest = "POINT(#{sw.fetch('lng')} #{sw.fetch('lat')})"
    self.northeast = "POINT(#{ne.fetch('lng')} #{ne.fetch('lat')})"
  end

  def viewable_by?(user)
    latest_subscription.present? && latest_subscription.viewable_by?(user)
  end

  def subscribed_by?(user)
    latest_subscription.present? && latest_subscription.subscribed_by?(user)
  end

  def redeemed_by?(user)
    latest_subscription.present? && latest_subscription.redeemed_by?(user)
  end

  def relevant_posts
    Post.published.associated_with([self, plot, plot&.project].compact).order(published_at: :desc)
  end

  private

  def sanitize_w3w
    return if w3w.blank?

    self.w3w = TileService.normalize_w3w(w3w)
  end
end
