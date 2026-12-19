# frozen_string_literal: true

RSpec.describe RedemptionInvite do
  describe 'validations' do
    it 'allows only one invite per subscription' do
      subscription = create(:subscription)
      create(:redemption_invite, subscription: subscription)

      duplicate = build(:redemption_invite, subscription: subscription)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors.full_messages).to include('Subscription already has an invite')
    end

    it 'allows an invite on each of two subscriptions' do
      create(:redemption_invite)

      expect(build(:redemption_invite)).to be_valid
    end
  end
end
