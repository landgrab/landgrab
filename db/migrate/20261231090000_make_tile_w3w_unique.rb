# frozen_string_literal: true

# One square of land must not be sold twice. This fails, changing nothing, if two tiles already share an address:
# decide which to keep by hand, as either may have subscriptions.
class MakeTileW3wUnique < ActiveRecord::Migration[8.1]
  def change
    add_index :tiles, :w3w, unique: true
  end
end
