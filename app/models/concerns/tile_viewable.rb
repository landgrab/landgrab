# frozen_string_literal: true

# For records that group tiles (Plot, Project): the including class defines #tiles_viewable_by(user)
module TileViewable
  extend ActiveSupport::Concern

  # Whether the user may view at least one of this record's tiles
  def viewable_by?(user)
    tiles_viewable_by(user).any?
  end
end
