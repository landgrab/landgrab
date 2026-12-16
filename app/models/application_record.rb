# frozen_string_literal: true

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true
  include Hashid::Rails
  include RandomPick

  class << self
    # The record a URL's :id (or :username) refers to, or nil. Models addressed some other way override this.
    def find_from_param(param)
      find_by_hashid(param.to_s)
    end

    # LIKE/ILIKE pattern matching +value+ anywhere, with %, _ and \ in +value+ matched literally.
    def contains_pattern(value)
      "%#{sanitize_sql_like(value.to_s)}%"
    end
  end
end
