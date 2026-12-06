# frozen_string_literal: true

# Lets the database pick one random record, so callers never need to load a whole table (or
# relation) just to call `.sample` on it. Works on any relation: `Tile.available.random`.
module RandomPick
  extend ActiveSupport::Concern

  class_methods do
    # One record picked at random by the database (nil if there are none)
    def random
      reorder(Arel.sql('RANDOM()')).first
    end
  end
end
