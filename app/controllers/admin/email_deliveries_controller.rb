# frozen_string_literal: true

module Admin
  class EmailDeliveriesController < BaseController
    TYPES = %w[BulletinDelivery TileReminderDelivery RedemptionReminderDelivery RedemptionInviteDelivery
               SubscriptionConfirmationDelivery].freeze
    STATUSES = %w[sent failed pending].freeze

    def index
      deliveries = EmailDelivery.all
      deliveries = deliveries.where(user_id: User.decode_id(params[:user])) if params[:user].present?
      deliveries = deliveries.where(type: params[:type]) if TYPES.include?(params[:type])
      deliveries = filter_by_status(deliveries)

      @email_deliveries = deliveries.includes(:user, :deliverable).order(id: :desc).page(params[:page])
    end

    private

    def filter_by_status(deliveries)
      case params[:status]
      when 'sent' then deliveries.sent
      when 'failed' then deliveries.failed
      when 'pending' then deliveries.pending
      else deliveries
      end
    end
  end
end
