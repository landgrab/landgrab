# frozen_string_literal: true

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true
  include Hashid::Rails
  include RandomPick

  class << self
    # LIKE/ILIKE pattern matching +value+ anywhere, with %, _ and \ in +value+ matched literally.
    def contains_pattern(value)
      "%#{sanitize_sql_like(value.to_s)}%"
    end
  end
end
