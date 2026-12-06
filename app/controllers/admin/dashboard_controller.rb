# frozen_string_literal: true

module Admin
  class DashboardController < BaseController
    def dashboard
      render 'admin/dashboard'
    end

    def settings; end
  end
end
