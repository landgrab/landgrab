# frozen_string_literal: true

RSpec.describe SubscriptionsHelper do
  it 'writes a single-digit day without a leading zero' do
    subscriber = create(:user)
    subscription = create(:subscription, subscriber:, created_at: Time.zone.local(2026, 3, 5, 12))

    expect(helper.subscription_redemption_text(subscription, subscriber)).to start_with('Sponsored by you since 5 March 2026')
  end
end
