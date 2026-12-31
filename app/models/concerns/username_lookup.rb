# frozen_string_literal: true

# Users are addressed in URLs by username rather than hashid
module UsernameLookup
  extend ActiveSupport::Concern

  class_methods do
    # Ignoring case, as no two usernames may differ only by case
    def find_from_param(param)
      find_by('LOWER(users.username) = LOWER(?)', param.to_s)
    end
  end
end
