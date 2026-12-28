# frozen_string_literal: true

RSpec.describe SubscriptionsHelper do
  describe '#subscription_redemption_text' do
    subject(:text) { helper.subscription_redemption_text(subscription, user) }

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber:, redeemer: user) }

    context 'when someone else subscribes' do
      let(:subscriber) { create(:user, first_name: 'Freya') }

      it { is_expected.to eq('Sponsored on your behalf by Freya') }
    end

    context 'when the subscription has no subscriber' do
      let(:subscriber) { nil }

      it { is_expected.to eq('Sponsored on your behalf') }
    end
  end
end
