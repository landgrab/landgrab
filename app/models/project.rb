# frozen_string_literal: true

class Project < ApplicationRecord # rubocop:disable Metrics/ClassLength
  include StoredImage
  include MediaLibrary
  include TileViewable

  has_many :plots, dependent: :restrict_with_exception
  has_many :tiles, through: :plots
  has_many :post_associations, as: :postable, inverse_of: :postable, dependent: :restrict_with_exception
  has_many :posts, through: :post_associations
  has_many :prices, dependent: :restrict_with_exception
  has_many :subscriptions, dependent: :restrict_with_exception

  SLUG_FORMAT = /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/

  validates :title, presence: true
  validates :slug, presence: true, uniqueness: true,
                   format: { with: SLUG_FORMAT, message: 'can only contain lowercase letters, numbers and single hyphens' }
  validate :slug_is_not_another_projects_hashid

  before_validation :assign_slug
  after_create :ensure_hashid_is_not_another_projects_slug
  validates :website, url: true, allow_blank: true

  # Setting only one of a reminder's subject and message would silently send no reminders, so require both or neither
  validates :tile_reminder_body, presence: { message: "can't be blank when a tile reminder email subject is set" },
                                 if: -> { tile_reminder_subject.present? }
  validates :tile_reminder_subject, presence: { message: "can't be blank when a tile reminder email message is set" },
                                    if: -> { tile_reminder_body.present? }
  validates :redemption_reminder_body, presence: { message: "can't be blank when a redemption reminder email subject is set" },
                                       if: -> { redemption_reminder_subject.present? }
  validates :redemption_reminder_subject, presence: { message: "can't be blank when a redemption reminder email message is set" },
                                          if: -> { redemption_reminder_body.present? }
  validates :subscription_confirmation_body, presence: { message: "can't be blank when a subscription confirmation email subject is set" },
                                             if: -> { subscription_confirmation_subject.present? }
  validates :subscription_confirmation_subject, presence: { message: "can't be blank when a subscription confirmation email message is set" },
                                                if: -> { subscription_confirmation_body.present? }
  validates :description, :welcome_text, :subscriber_benefits, :tile_reminder_body, :redemption_reminder_body,
            :subscription_confirmation_body, internal_links: true

  stored_image :hero_image, url_attribute: :hero_image_url, variants: StoredImage::HERO_IMAGE_VARIANTS,
                            placeholder: -> { PlaceholderImageService.url(width: 800, height: 400, text: title) }
  stored_image :logo, url_attribute: :logo_url, variants: StoredImage::LOGO_VARIANTS,
                      placeholder: -> { PlaceholderImageService.url(width: 400, height: 400, text: 'Logo') }

  auto_strip_attributes :title, :hero_image_url, :logo_url, :website, squish: true
  auto_strip_attributes :description, :welcome_text, :subscriber_benefits, :tile_reminder_body,
                        :redemption_reminder_body, :subscription_confirmation_body
  auto_strip_attributes :tile_reminder_subject, :redemption_reminder_subject, :subscription_confirmation_subject, squish: true

  scope :publicly_listed, -> { where(public: true) }

  # Tile reminders are sent only by projects whose admins have written both parts
  scope :sending_tile_reminders, -> { where.not(tile_reminder_subject: [nil, '']).where.not(tile_reminder_body: [nil, '']) }

  def sending_tile_reminders?
    tile_reminder_subject.present? && tile_reminder_body.present?
  end

  # Redemption reminders are sent only by projects whose admins have written both parts
  scope :sending_redemption_reminders, lambda {
    where.not(redemption_reminder_subject: [nil, '']).where.not(redemption_reminder_body: [nil, ''])
  }

  def sending_redemption_reminders?
    redemption_reminder_subject.present? && redemption_reminder_body.present?
  end

  # Subscription confirmation emails are sent only by projects whose admins have written both parts
  def sending_subscription_confirmations?
    subscription_confirmation_subject.present? && subscription_confirmation_body.present?
  end

  class << self
    # Projects are addressed by slug in URLs, but hashids still work (and are what we store externally)
    def find_from_param(param)
      param = param.to_s
      find_by(slug: param.downcase) || find_by_hashid(param.upcase)
    end

    # The only public project is implied; otherwise a public project may be chosen by slug or hashid
    def chosen_from_public(param)
      public_projects = publicly_listed
      return public_projects.first if public_projects.one?
      return if param.blank?

      project = find_from_param(param)
      project if project&.public?
    end

    def find_from_param!(param)
      find_from_param(param) || raise(ActiveRecord::RecordNotFound.new("Couldn't find Project '#{param}'", name, :slug, param))
    end
  end

  # Use the saved slug so a form that is re-rendered with an unsaved slug edit still posts to the right URL
  def to_param
    slug_in_database.presence || super
  end

  delegate :viewable_by, to: :tiles, prefix: true

  def relevant_posts
    posts.published.order(published_at: :desc)
  end

  def random_available_tile
    plots.with_available_tiles.random&.random_available_tile
  end

  private

  # A blank slug is generated from the title; one typed in is tidied but must otherwise be unique
  def assign_slug
    if slug.present?
      self.slug = slug.parameterize
    elsif title.present?
      self.slug = available_slug(title.parameterize)
    end
  end

  def available_slug(base)
    candidate = base
    suffix = 1
    candidate = "#{base}-#{suffix += 1}" while Project.where.not(id:).exists?(slug: candidate)
    candidate
  end

  # Lookups try the slug first, so a slug equal to another project's hashid would serve the wrong project.
  # This covers existing projects; ensure_hashid_is_not_another_projects_slug covers ones yet to be created.
  def slug_is_not_another_projects_hashid
    return if slug.blank?

    other = Project.find_by_hashid(slug.upcase)
    errors.add(:slug, 'is already in use as a reference for another project') if other.present? && other != self
  end

  # A hashid is only known once the id is assigned, so a new project can still end up with a hashid that an
  # existing slug already spells. Refuse it (rolling back the save): a retry gets the next id and a new hashid.
  def ensure_hashid_is_not_another_projects_slug
    return unless Project.where.not(id:).exists?(slug: hashid.downcase)

    errors.add(:base, 'Could not allocate a reference for this project; please try again')
    raise ActiveRecord::RecordInvalid, self
  end
end
