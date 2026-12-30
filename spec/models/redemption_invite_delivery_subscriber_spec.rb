# frozen_string_literal: true

RSpec.describe RedemptionInviteDelivery do
  it 'gives a readable reason for not sending when the subscription has no subscriber' do
    invite = create(:redemption_invite, recipient_email: 'gift@example.com', subscription: create(:subscription, subscriber: nil))
    delivery = invite.deliveries.create!(email: invite.recipient_email)

    expect(delivery.skip_reason).to eq('The subscription has no subscriber to send the gift from')
  end
end
