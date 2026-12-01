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
    case postable
    when Project then postable.id
    when Plot, Tile then postable.project&.id
    end
  end

  private

  def postable_in_posts_single_project
    return if project_id.nil? || post.nil? || post.project_ids.all?(project_id)

    errors.add(:postable, 'is in a different project to the rest of this post')
  end
end
