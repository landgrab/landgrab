# frozen_string_literal: true

module Users
  class OmniauthCallbacksController < Devise::OmniauthCallbacksController
    FAILURE_MESSAGES = {
      unverified_email: "Google didn't give us a verified email address, so we couldn't sign you in with it.",
      provider_conflict: 'Your account is already connected to a different Google account. Please contact us.'
    }.freeze

    # The callback URL is not a page to come back to after signing in
    skip_before_action :store_location

    def google_oauth2
      result = AuthIdentitySignInService.call(request.env['omniauth.auth'], referral_token: session.delete(:referral_token))

      if result.success?
        flash[:notice] = 'Signed in with Google.'
        sign_in_and_redirect result.user, event: :authentication
      else
        redirect_to new_user_session_path, flash: { danger: FAILURE_MESSAGES.fetch(result.outcome) }
      end
    end

    def failure
      redirect_to new_user_session_path,
                  flash: { danger: "We couldn't sign you in with Google. Please try again, or use your email and password." }
    end
  end
end
