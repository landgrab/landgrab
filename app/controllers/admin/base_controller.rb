# frozen_string_literal: true

module Admin
  class BaseController < ApplicationController
    before_action :check_admin

    private

    def check_admin
      return if current_user&.admin?

      render_not_found
    end
  end
end
