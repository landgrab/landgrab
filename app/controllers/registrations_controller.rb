# frozen_string_literal: true

# Extends https://github.com/heartcombo/devise/blob/main/app/controllers/devise/registrations_controller.rb
class RegistrationsController < Devise::RegistrationsController
  skip_before_action :authenticate_user!, only: %i[referral]

  helper_method :sign_up_journey

  def referral
    session[:referral_token] = params[:referral_token]
    redirect_to new_user_registration_path, flash: { notice: "You've been invited! Create an account to get started." }
  end

  def edit; end

  def edit_password
    set_minimum_password_length
  end

  def create
    super { |user| attribute_referrer(user) if user.persisted? }
  end

  # Devise re-renders the profile form on any failure, so send password errors back to the password page
  def update
    super do |user|
      if user.errors.any? && params[:user].key?(:password)
        user.clean_up_passwords
        set_minimum_password_length
        return respond_with(user, action: :edit_password)
      end
    end
  end

  private

  # Credits whoever's referral link the new user followed, consuming the token held in the session
  def attribute_referrer(user)
    return if session[:referral_token].blank?

    referrer = User.find_by(referral_token: session.delete(:referral_token))
    user.update!(referrer:) if referrer && referrer != user
  end

  # Read from the page they will be sent to after signing up, so it follows whatever link they last followed
  def sign_up_journey
    @sign_up_journey ||= SignUpJourney.from_location(session[stored_location_key_for(:user)])
  end

  def after_update_path_for(_resource)
    edit_profile_path
  end

  # Allow updating other attributes if replacement password is not provided
  def update_resource(resource, params)
    if params[:password].blank?
      params.delete('current_password')
      resource.update_without_password(params)
    else
      resource.update_with_password(params)
    end
  end
end
