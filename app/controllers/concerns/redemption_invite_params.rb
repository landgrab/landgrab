# frozen_string_literal: true

# The request parameters the customer and admin controllers accept for a redemption invite.
module RedemptionInviteParams
  extend ActiveSupport::Concern

  private

  # The form submits the subscription's hashid, so it is swapped for the id
  def redemption_invite_params_for_create
    params.expect(redemption_invite: %i[subscription_id recipient_name recipient_email]).tap do |tmp|
      tmp[:subscription_id] = Subscription.decode_id(tmp[:subscription_id])
    end
  end

  def redemption_invite_params_for_update
    params.expect(redemption_invite: %i[recipient_name recipient_email])
  end
end
