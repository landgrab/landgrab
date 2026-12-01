# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'subscription:backfill_redeemed_at' do # rubocop:disable RSpec/DescribeClass
  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?('subscription:backfill_redeemed_at')
    Rake::Task['subscription:backfill_redeemed_at'].reenable
  end

  def backfilled(redeemer_joined:, subscription_created:)
    redeemer = create(:user, created_at: redeemer_joined)
    subscription = create(:subscription, redeemer:, created_at: subscription_created)
    subscription.update_columns(redeemed_at: nil) # rubocop:disable Rails/SkipsModelValidations
    expect { Rake::Task['subscription:backfill_redeemed_at'].invoke }.to output(/Back-filled redeemed_at on 1 /).to_stdout
    subscription.reload.redeemed_at
  end

  it 'uses when the redeemer registered if that is later than the subscription' do
    expect(backfilled(redeemer_joined: 5.days.ago, subscription_created: 10.days.ago)).to be_within(1.second).of(5.days.ago)
  end

  it 'uses when the subscription was created if that is later than the redeemer registering' do
    expect(backfilled(redeemer_joined: 10.days.ago, subscription_created: 5.days.ago)).to be_within(1.second).of(5.days.ago)
  end

  it 'leaves subscriptions without a redeemer alone' do
    subscription = create(:subscription)

    expect { Rake::Task['subscription:backfill_redeemed_at'].invoke }.to output(/on 0 subscriptions/).to_stdout
    expect(subscription.reload.redeemed_at).to be_nil
  end
end
