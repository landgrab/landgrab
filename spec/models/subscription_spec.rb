# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Subscription do
  describe '#assign_latest_subscription' do
    let(:subscr) { create(:subscription, tile: nil) }
    let(:tile) { create(:tile) }

    it 'assigns subscription as latest_subscription for tile' do
      expect { subscr.update(tile:) }.to change { tile.reload.latest_subscription }.from(nil).to(subscr)
    end
  end

  describe 'tile project rule' do
    let(:project) { create(:project) }
    let(:subscr) { create(:subscription, project:) }

    it 'accepts a tile in the subscription project' do
      expect(subscr.update(tile: create(:tile, plot: create(:plot, project:)))).to be true
    end

    it 'rejects a tile in another project' do
      expect(subscr.update(tile: create(:tile, plot: create(:plot)))).to be false
    end

    it 'accepts an orphaned tile' do
      expect(subscr.update(tile: create(:tile))).to be true
    end

    it 'does not revalidate an unchanged tile when other fields change' do
      subscr.update!(tile: create(:tile, plot: create(:plot, project:)))
      subscr.tile.plot.update_column(:project_id, create(:project).id) # rubocop:disable Rails/SkipsModelValidations

      expect(subscr.reload.update(stripe_status: 'canceled')).to be true
    end
  end

  describe '.usable' do
    it 'includes active, trialing and past_due subscriptions only' do
      statuses = described_class.stripe_statuses.keys
      subs = statuses.index_with { |status| create(:subscription, stripe_status: status) }

      expect(described_class.usable).to match_array(subs.values_at('active', 'trialing', 'past_due'))
    end
  end

  describe '#usable_stripe_status?' do
    it 'agrees with the usable scope' do
      described_class.stripe_statuses.each_key do |status|
        subscription = create(:subscription, stripe_status: status)

        expect(subscription.usable_stripe_status?).to eq(described_class.usable.exists?(subscription.id))
      end
    end
  end

  describe 'viewing' do
    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: create(:user), redeemer: user) }

    it 'lets the subscriber and the redeemer view while usable' do
      expect([subscription.subscriber, user].map { |u| subscription.viewable_by?(u) }).to eq([true, true])
    end

    it 'agrees with the viewable_by scope' do
      expect(described_class.viewable_by(user)).to contain_exactly(subscription)
    end

    it 'lets nobody view once cancelled' do
      subscription.update!(stripe_status: 'canceled')

      expect([subscription.viewable_by?(user), described_class.viewable_by(user).exists?]).to eq([false, false])
    end
  end

  describe 'redeemed_at' do
    include ActiveSupport::Testing::TimeHelpers

    let(:subscription) { create(:subscription) }

    it 'is blank until there is a redeemer' do
      expect(subscription.redeemed_at).to be_nil
    end

    it 'is set when a redeemer is assigned' do
      freeze_time do
        subscription.update!(redeemer: create(:user))

        expect(subscription.redeemed_at).to eq Time.current
      end
    end

    it 'is restarted when the redeemer changes' do
      subscription.update!(redeemer: create(:user), redeemed_at: 5.days.ago)
      subscription.update!(redeemer: create(:user))

      expect(subscription.redeemed_at).to be_within(1.minute).of(Time.current)
    end

    it 'is wiped when the redeemer is removed' do
      subscription.update!(redeemer: create(:user))
      subscription.update!(redeemer: nil)

      expect(subscription.redeemed_at).to be_nil
    end

    it 'is left alone when other attributes change' do
      subscription.update!(redeemer: create(:user), redeemed_at: 5.days.ago)
      subscription.update!(stripe_status: 'past_due')

      expect(subscription.redeemed_at).to be_within(1.minute).of(5.days.ago)
    end
  end
end
