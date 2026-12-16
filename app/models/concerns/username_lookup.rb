# frozen_string_literal: true

# Users are addressed in URLs by username rather than hashid
module UsernameLookup
  extend ActiveSupport::Concern

  class_methods do
    def find_from_param(param)
      find_by(username: param.to_s)
    end
  end
end
