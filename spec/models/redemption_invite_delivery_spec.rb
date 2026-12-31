# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RedemptionInviteDelivery do
  let(:subscription) { create(:subscription, subscriber: create(:user)) }
  let(:invite) { create(:redemption_invite, recipient_email: 'gift@example.com', subscription:) }
  let(:delivery) { create(:redemption_invite_delivery, deliverable: invite, email: 'gift@example.com') }

  describe '#skip_reason' do
    it 'is nil while the invite is still wanted' do
      expect(delivery.skip_reason).to be_nil
    end

    it 'notes the invite email has changed' do
      invite.update!(recipient_email: 'other@example.com')

      expect(delivery.skip_reason).to eq 'The invite has since been sent to a different email'
    end

    it 'notes the subscription is no longer usable' do
      subscription.update!(stripe_status: :canceled)

      expect(delivery.skip_reason).to eq 'The subscription is no longer usable'
    end

    it 'notes the invite no longer exists' do
      delivery.update!(deliverable: nil)

      expect(delivery.skip_reason).to eq 'The invite no longer exists'
    end
  end

  describe '#recipient_email' do
    it 'is the address it was queued for, as the recipient is not a user' do
      expect(delivery.recipient_email).to eq 'gift@example.com'
      expect(delivery).not_to be_to_user
    end
  end
end
