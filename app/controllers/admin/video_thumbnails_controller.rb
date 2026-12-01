# frozen_string_literal: true

module Admin
  # Immediate thumbnail uploads for the admin media library, ahead of the owning record being saved.
  class VideoThumbnailsController < ApplicationController
    before_action :check_admin
    before_action :check_attachments_enabled

    def create
      blob = VideoThumbnailService.store(params[:url].to_s, alt: params[:alt])

      render json: helpers.media_image_json(blob), status: :created
    rescue VideoThumbnailService::Error => e
      render json: { error: "Video thumbnail #{e.message}" }, status: :unprocessable_content
    end

    private

    def check_attachments_enabled
      render_not_found unless LandgrabService.attachments_enabled?
    end
  end
end
