# frozen_string_literal: true

module Admin
  class EmailDeliveriesController < ApplicationController
    before_action :check_admin

    TYPES = %w[BulletinDelivery].freeze
    STATUSES = %w[sent failed pending].freeze

    def index
      deliveries = EmailDelivery.all
      deliveries = deliveries.where(user_id: User.decode_id(params[:user])) if params[:user].present?
      deliveries = deliveries.where(type: params[:type]) if TYPES.include?(params[:type])
      deliveries = deliveries.public_send(params[:status]) if STATUSES.include?(params[:status])

      @email_deliveries = deliveries.includes(:user).order(id: :desc).page(params[:page])
    end
  end
end
