# frozen_string_literal: true

class PostAssociation < ApplicationRecord
  belongs_to :post

  belongs_to :postable, polymorphic: true

  validates :postable_id,
            uniqueness: {
              scope: %i[postable_type post],
              message: 'is already associated with this post'
            }

  validate :postable_in_posts_single_project, on: :create

  # The project a tile, plot or project postable belongs to; teams (and orphaned tiles) have none
  def project_id
    owning_project&.id
  end

  # e.g. 'plot "North Field"', 'tile ///a.b.c' or 'project "Oak Wood"'
  def postable_description
    case postable
    when Project then "project \"#{postable.title}\""
    when Plot then "plot \"#{postable.title}\""
    when Tile then "tile ///#{postable.w3w}"
    end
  end

  def owning_project
    case postable
    when Project then postable
    when Plot, Tile then postable.project
    end
  end

  private

  def postable_in_posts_single_project
    return if project_id.nil? || post.nil? || post.project_ids.all?(project_id)

    errors.add(:base, different_project_message)
  end

  def different_project_message
    conflicting = post.post_associations.reject { |other| other.project_id.nil? || other.project_id == project_id }.first
    return 'A post can only be attached to land within a single project' if conflicting.nil?

    "A post can only be attached to land within a single project, but #{postable_description} is from " \
      "project \"#{owning_project.title}\", while #{conflicting.postable_description} is from " \
      "project \"#{conflicting.owning_project.title}\""
  end
end
