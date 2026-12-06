# frozen_string_literal: true

module Users
  class OmniauthCallbacksController < Devise::OmniauthCallbacksController
    FAILURE_MESSAGES = {
      unverified_email: "%<provider>s didn't give us a verified email address, so we couldn't sign you in with it.",
      provider_conflict: 'Your account is already connected to a different %<provider>s account. Please contact us.'
    }.freeze

    # The callback URL is not a page to come back to after signing in
    skip_before_action :store_location

    def google_oauth2
      sign_in_with_provider
    end

    def linkedin
      sign_in_with_provider
    end

    def failure
      redirect_to new_user_session_path,
                  flash: { danger: "We couldn't sign you in with #{provider_name(failed_strategy.name)}. " \
                                   'Please try again, or use your email and password.' }
    end

    private

    def sign_in_with_provider
      auth = request.env['omniauth.auth']
      result = AuthIdentitySignInService.call(auth, referral_token: session.delete(:referral_token))
      name = provider_name(auth.provider)

      if result.success?
        flash[:notice] = "Signed in with #{name}."
        sign_in_and_redirect result.user, event: :authentication
      else
        redirect_to new_user_session_path,
                    flash: { danger: format(FAILURE_MESSAGES.fetch(result.outcome), provider: name) }
      end
    end

    def provider_name(provider)
      AuthIdentity::PROVIDER_NAMES.fetch(provider.to_s, 'that provider')
    end
  end
end
