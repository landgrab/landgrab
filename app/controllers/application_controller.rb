# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include ProjectScoped

  before_action :authenticate_user!

  before_action :configure_permitted_parameters, if: :devise_controller?

  before_action :store_location

  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found

  helper_method :embed_legend?

  protected

  def configure_permitted_parameters
    keys = %i[first_name last_name username website_url website_title]
    devise_parameter_sanitizer.permit(:sign_up, keys:)
    devise_parameter_sanitizer.permit(:account_update, keys:)
  end

  # Store current URL for use in post-login/register redirect.
  def store_location
    return if user_signed_in?
    return if request.post?
    return unless request.format.html? # skip JSON/CSV etc.
    return if %w[
      /
      /users/sign_in
      /users/sign_up
      /users/password/new
    ].include?(request.path)

    store_location_for(:user, request.fullpath)
  end

  # Devise: Path for sending users to after they log in or register
  def after_sign_in_path_for(_resource)
    stored_location_for(:user) || root_path
  end

  def log_error(message)
    Sentry.capture_message(message)

    message
  end

  def log_event_mixpanel(event_type, event_data = {})
    flash['a'] ||= {}
    flash['a']['mixpanel'] ||= []
    flash['a']['mixpanel'] << { 'event_type' => event_type, 'event_data' => event_data }
  end

  private

  def render_not_found
    render file: Rails.public_path.join('404.html'), status: :not_found, layout: false
  end

  def check_admin
    return if current_user&.admin?

    render_not_found
  end

  def ensure_stripe_enrollment
    return if current_user.nil?
    return if current_user.stripe_customer_id.present?

    StripeCustomerCreateJob.perform_now(current_user)

    current_user.reload
  end

  def render_embed
    # Set CSP policy header to allow embedding this in specified external domains
    # https://developer.mozilla.org/en-US/docs/Web/HTTP/Headers/Content-Security-Policy/frame-ancestors
    response.headers['Content-Security-Policy'] = "frame-ancestors #{ENV.fetch('EMBED_CSP_DOMAINS', 'http://example.com')}"
    render layout: false
  end

  # Embeds hide the map legend unless asked for it with `?legend=1`
  def embed_legend?
    ActiveModel::Type::Boolean.new.cast(params[:legend]) || false
  end

  def render_csv(filename_prefix)
    filename = "#{filename_prefix}-#{Time.zone.now.strftime('%Y-%m-%dT%H-%M-%S')}.csv"
    response.headers['Content-Type'] = 'text/csv'
    response.headers['Content-Disposition'] = "attachment; filename=#{filename}"
  end
end
