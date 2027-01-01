# frozen_string_literal: true

class Post < ApplicationRecord
  include MediaLibrary

  attr_accessor :publish_immediately, :tile_w3w_list

  belongs_to :author, class_name: 'User', inverse_of: :posts_authored

  has_many :post_associations, dependent: :destroy
  has_many :associated_teams, through: :post_associations, source: :postable, source_type: 'Team'
  has_many :associated_projects, through: :post_associations, source: :postable, source_type: 'Project'
  has_many :associated_plots, through: :post_associations, source: :postable, source_type: 'Plot'
  has_many :associated_tiles, through: :post_associations, source: :postable, source_type: 'Tile'
  has_many :post_views, dependent: :destroy
  has_many :comments, dependent: :restrict_with_exception
  has_many :bulletin_posts, dependent: :restrict_with_exception
  has_many :bulletins, through: :bulletin_posts

  if LandgrabService.attachments_enabled?
    has_one_attached :hero_image do |attachable|
      attachable.variant :thumb, resize_to_fill: [100, 100]
    end
    validates :hero_image, image_attachment: true
  end

  # Empty until the image has been analysed. Like hero_image, only for use where uploads are configured.
  def hero_image_dimensions
    hero_image.attached? ? ImageDimensions.of(hero_image) : {}
  end

  validates :title, presence: true
  validates :body, presence: true
  validates :preview, :body, internal_links: true
  validate :tile_w3w_list_addresses_known

  scope :published, ->(value = true) { value ? where('published_at IS NOT NULL AND published_at <= ?', Time.zone.now) : where('published_at IS NULL OR published_at > ?', Time.zone.now) }
  scope :associated_with, ->(postables) { where(id: PostAssociation.where(postable: postables).select(:post_id)) }
  scope :title, ->(value) { where('posts.title ILIKE ?', contains_pattern(value)) }
  scope :body, ->(value) { where('posts.body ILIKE ?', contains_pattern(value)) }
  scope :preview, ->(value) { where('posts.preview ILIKE ?', contains_pattern(value)) }

  auto_strip_attributes :title, squish: true
  auto_strip_attributes :body, :preview

  W3W_REGEX = %r{/{3}([a-z]+\.[a-z]+\.[a-z]+)}i

  def mentioned_w3w
    body.scan(W3W_REGEX).map { |(address)| address.downcase }.uniq
  end

  # A random available tile for subscribing to see this post: from its associated tiles if any of
  # them are available, else from its associated plots, else from its associated projects
  def random_available_associated_tile
    [
      Tile.where(id: associated_tiles.select(:id)),
      Tile.where(plot_id: associated_plots.select(:id)),
      Tile.where(plot_id: Plot.where(project_id: associated_projects.select(:id)).select(:id))
    ].each do |tiles|
      tile = tiles.available.random
      return tile if tile
    end
    nil
  end

  def mentioned_tiles
    Tile.where(w3w: mentioned_w3w)
  end

  # Associates any tiles mentioned in the body that are not already associated
  def associate_mentioned_tiles
    (mentioned_tiles - associated_tiles).each do |tile|
      post_associations.create(postable: tile)
    end
  end

  # The users who can view this post, as a User relation
  def viewers
    PostViewersService.call(self)
  end

  def viewed_by_users
    User.joins(:post_views).where(post_views: { post_id: id }).distinct
  end

  # Whether the user is one of the post's viewers: a single existence query against the same
  # SQL that defines #viewers, so the rules live in one place (see PostViewersService)
  def viewable_by?(user)
    viewers.exists?(id: user.id)
  end

  # Ids of the projects this post is attached to, directly or via its plots and tiles (teams are ignored)
  def project_ids
    return [] if new_record?

    ids_for = ->(type) { post_associations.where(postable_type: type).pluck(:postable_id) }
    (ids_for.call('Project') +
      Plot.where(id: ids_for.call('Plot')).pluck(:project_id) +
      Tile.joins(:plot).where(id: ids_for.call('Tile')).pluck('plots.project_id')).uniq
  end

  # The one project this post is about, or nil when it has none (or, for a legacy post, several)
  def project
    ids = project_ids
    Project.find(ids.first) if ids.one?
  end

  private

  def tile_w3w_list_addresses_known
    unknown = PostAssociationSyncService.unknown_w3w_addresses(tile_w3w_list)
    return if unknown.empty?

    errors.add(:base, PostAssociationSyncService.unknown_w3w_message(unknown))
  end
end
