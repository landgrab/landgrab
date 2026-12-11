# frozen_string_literal: true

class Plot < ApplicationRecord
  include StoredImage
  include MediaLibrary
  include TileViewable

  MAP_TILE_LIMIT = 200
  MAP_UNAVAILABLE_TILE_LIMIT = 99 # leaves room for 101 available tiles, so maps can say "over 100"
  MAX_BOUNDING_BOX_DIMENSION = 0.005
  DEFAULT_COORDS = [51.4778, -0.0014].freeze # Greenwich Observatory

  belongs_to :project
  has_many :tiles, dependent: :nullify
  has_many :post_associations, as: :postable, inverse_of: :postable, dependent: :restrict_with_exception
  has_many :posts, through: :post_associations

  default_scope { order(:id) }

  validates :title, presence: true
  validates :polygon, presence: true
  validates :description, no_admin_links: true

  stored_image :hero_image, url_attribute: :hero_image_url, variants: StoredImage::HERO_IMAGE_VARIANTS,
                            placeholder: -> { PlaceholderImageService.url(width: 800, height: 400, text: title) }

  validate :validate_bounding_box_dimensions
  validate :validate_overlapping_polygons

  auto_strip_attributes :title, :hero_image_url, squish: true

  enum :tile_population_status, {
    pending: 0,
    in_progress: 1,
    succeeded: 2,
    errored: 3
  }, prefix: true

  scope :with_available_tiles, -> { left_joins(tiles: :latest_subscription).where(latest_subscription: { id: nil }) }

  def random_available_tile
    tiles.available.random
  end

  def centroid_coords
    RGeo::Cartesian::PointImpl.new(RGeo::Cartesian::Factory.new, polygon.centroid.x, polygon.centroid.y)
  end

  def centroid_coords_display
    [centroid_coords.x, centroid_coords.y].map { |x| format('%.6f', x) }.join(', ')
  end

  def bounding_box
    x_coords = polygon.coordinates.first.pluck(0)
    y_coords = polygon.coordinates.first.pluck(1)

    northeast = RGeo::Cartesian::PointImpl.new(RGeo::Cartesian::Factory.new, x_coords.max, y_coords.max)
    southwest = RGeo::Cartesian::PointImpl.new(RGeo::Cartesian::Factory.new, x_coords.min, y_coords.min)

    RGeo::Cartesian::BoundingBox.create_from_points(southwest, northeast)
  end

  def area
    wkt = polygon.as_json
    @area_memo = nil unless @area_memo&.first == wkt
    @area_memo ||= [wkt, calculate_area(wkt)]
    @area_memo.last
  end

  def area_formatted_metric
    square_metres = area
    if square_metres <= 100_000
      "#{format('%.1f', square_metres)} m²"
    else
      "#{format('%.2g', square_metres / 1_000_000)} km²"
    end
  end

  def area_formatted_acres
    "#{format('%.3f', area / 4046.86)} acres"
  end

  def coordinates_display
    "POLYGON ((#{polygon.coordinates.first.map { |coord| coord.map { |x| format('%.6f', x) }.join(' ') }.join(', ')}))"
  end

  def non_subscribed_tiles
    tiles.where.missing(:latest_subscription)
  end

  def overlapping_polygons
    return if polygon.nil?

    Plot
      .select('plots.id, plots.title, plots.polygon')
      .joins('INNER JOIN plots p2 ON plots.id != p2.id')
      .where('ST_Intersects(plots.polygon, ST_GeomFromText(?, 0))', polygon.as_json)
      .where.not(id:)
      .distinct
  end

  delegate :viewable_by, to: :tiles, prefix: true

  # Up to MAP_TILE_LIMIT tiles, sampling at most MAP_UNAVAILABLE_TILE_LIMIT unavailable
  # tiles and filling the rest with available ones
  def tiles_for_map
    unavailable = tiles.unavailable.random_sample(MAP_UNAVAILABLE_TILE_LIMIT).to_a
    available = tiles.available.random_sample(MAP_TILE_LIMIT - unavailable.size).to_a
    unavailable + available
  end

  def relevant_posts
    Post.published.associated_with([self, project].compact).order(published_at: :desc)
  end

  private

  # See https://gis.stackexchange.com/questions/153192
  def calculate_area(wkt)
    bind = ActiveRecord::Relation::QueryAttribute.new('polygon', wkt, ActiveModel::Type::String.new)
    Float(self.class.connection.select_value('SELECT ST_Area(geography(ST_GeomFromText($1::text, 4326)))', 'Plot Area', [bind]))
  end

  def validate_bounding_box_dimensions
    return if polygon.nil?

    errors.add(:polygon, 'is too wide') if bounding_box.x_span > MAX_BOUNDING_BOX_DIMENSION
    errors.add(:polygon, 'is too high') if bounding_box.y_span > MAX_BOUNDING_BOX_DIMENSION
  end

  def validate_overlapping_polygons
    overlaps = overlapping_polygons
    return if overlaps.blank?

    errors.add(:polygon, "intersects with other plot(s) - #{overlaps.map(&:title).join(', ')}")
  end
end
