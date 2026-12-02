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
  end

  media_library

  validates :title, presence: true
  validates :body, presence: true
  validate :tile_w3w_list_addresses_known
  validate :associated_with_a_single_project

  scope :published, ->(value = true) { value ? where('published_at IS NOT NULL AND published_at <= ?', Time.zone.now) : where('published_at IS NULL OR published_at > ?', Time.zone.now) }
  scope :title, ->(value) { where('posts.title ILIKE ?', "%#{value}%") }
  scope :body, ->(value) { where('posts.body ILIKE ?', "%#{value}%") }
  scope :preview, ->(value) { where('posts.preview ILIKE ?', "%#{value}%") }

  auto_strip_attributes :title, squish: true
  auto_strip_attributes :body, :preview

  W3W_REGEX = %r{/{3}([a-z]+\.[a-z]+\.[a-z]+)}

  def mentioned_w3w
    body.scan(W3W_REGEX).uniq.map(&:first)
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

  # Viewable if user has subscribed to any associated tile
  def viewable_by?(user)
    # Handle association types separately to optimise N+1 queries
    viewable_by_via_tile?(user) ||
      viewable_by_via_plot?(user) ||
      viewable_by_via_project?(user) ||
      viewable_by_via_team?(user)
  end

  def viewable_by_via_tile?(user)
    post_associations.where(postable_type: 'Tile')
                     .includes(postable: :latest_subscription)
                     .any? { |a| a.postable.viewable_by?(user) }
  end

  def viewable_by_via_plot?(user)
    post_associations.where(postable_type: 'Plot')
                     .includes(postable: { tiles: :latest_subscription })
                     .any? { |a| a.postable.viewable_by?(user) }
  end

  def viewable_by_via_project?(user)
    post_associations.where(postable_type: 'Project')
                     .any? { |a| a.postable.viewable_by?(user) }
  end

  def viewable_by_via_team?(user)
    return false if user.team_id.nil?

    post_associations.where(postable_type: 'Team', postable_id: user.team_id)
                     .any?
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

  def associated_with_a_single_project
    return if project_ids.size <= 1

    errors.add(:base, 'A post can only be attached to land within a single project')
  end

  def tile_w3w_list_addresses_known
    unknown = PostAssociationSyncService.unknown_w3w_addresses(tile_w3w_list)
    return if unknown.empty?

    errors.add(:base, PostAssociationSyncService.unknown_w3w_message(unknown))
  end
end
