# frozen_string_literal: true

module Admin
  class BaseController < ApplicationController
    before_action :check_admin

    private

    def check_admin
      return if current_user&.admin?

      render_not_found
    end

    def check_attachments_enabled
      render_not_found unless LandgrabService.attachments_enabled?
    end
  end
end
