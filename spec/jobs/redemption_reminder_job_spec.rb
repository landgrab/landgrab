# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RedemptionReminderJob do
  include ActiveJob::TestHelper

  let(:project) do
    create(:project, redemption_reminder_subject: 'Redeem your tile', redemption_reminder_body: 'Redeem it or gift it')
  end
  let(:subscriber) { create(:user) }

  def unredeemed_subscription(days_ago:, **attrs)
    create(:subscription, project:, subscriber:, redeemer: nil, created_at: days_ago.days.ago - 1.hour, **attrs)
  end

  def perform
    described_class.perform_now
    RedemptionReminderDelivery.all
  end

  [3, 10, 30].each do |days|
    it "queues a reminder for a subscriber whose subscription is unredeemed #{days} days after subscribing" do
      subscription = unredeemed_subscription(days_ago: days)

      expect { described_class.perform_now }.to have_enqueued_job(EmailDeliveryJob).once
      expect(RedemptionReminderDelivery.all).to contain_exactly(
        have_attributes(deliverable: subscription, user: subscriber, reminder_days: days, sent_at: nil)
      )
    end
  end

  it 'makes up for a missed run within the catch-up window' do
    unredeemed_subscription(days_ago: 5)

    expect(perform.map(&:reminder_days)).to eq [3]
  end

  it 'does not remind between reminders, or long after one became due' do
    [1, 7, 14, 25, 34].each { |days| unredeemed_subscription(days_ago: days) }

    expect(perform).to be_empty
  end

  it 'does not queue the same reminder twice' do
    unredeemed_subscription(days_ago: 3)
    described_class.perform_now

    expect { described_class.perform_now }.not_to change(RedemptionReminderDelivery, :count)
  end

  it 'does not queue an earlier reminder once a later one has been sent' do
    subscription = unredeemed_subscription(days_ago: 3)
    create(:redemption_reminder_delivery, deliverable: subscription, user: subscriber, metadata: { reminder_days: 10 })

    expect { described_class.perform_now }.not_to change(RedemptionReminderDelivery, :count)
  end

  it 'still reminds others after a reminded subscription has been deleted' do
    deleted = unredeemed_subscription(days_ago: 3)
    create(:redemption_reminder_delivery, deliverable: deleted, user: subscriber, metadata: { reminder_days: 3 })
    deleted.destroy!
    unredeemed_subscription(days_ago: 3)

    expect { described_class.perform_now }.to have_enqueued_job(EmailDeliveryJob).once
  end

  it 'queues a later reminder after an earlier one' do
    subscription = unredeemed_subscription(days_ago: 10)
    create(:redemption_reminder_delivery, deliverable: subscription, user: subscriber, metadata: { reminder_days: 3 })

    expect(perform.map(&:reminder_days)).to contain_exactly(3, 10)
  end

  it 'reminds for a free trial in the same way' do
    unredeemed_subscription(days_ago: 3, stripe_status: 'trialing', trial_started_at: 3.days.ago)

    expect(perform.map(&:reminder_days)).to eq [3]
  end

  it 'does not remind once someone has redeemed the subscription' do
    unredeemed_subscription(days_ago: 3).update!(redeemer: create(:user))

    expect(perform).to be_empty
  end

  it 'does not remind a subscriber who has given a gift recipient an email address' do
    create(:redemption_invite, subscription: unredeemed_subscription(days_ago: 3), recipient_email: 'gift@example.com')

    expect(perform).to be_empty
  end

  it 'still reminds while a gift invite has no email address' do
    create(:redemption_invite, subscription: unredeemed_subscription(days_ago: 3), recipient_email: '')

    expect(perform.map(&:reminder_days)).to eq [3]
  end

  it 'does not remind when the subscription is no longer usable' do
    unredeemed_subscription(days_ago: 3, stripe_status: 'canceled')

    expect(perform).to be_empty
  end

  it 'does not remind for a project without a message' do
    project.assign_attributes(redemption_reminder_body: '')
    project.save!(validate: false)
    unredeemed_subscription(days_ago: 3)

    expect(perform).to be_empty
  end

  it 'does not remind for a project without a subject' do
    project.assign_attributes(redemption_reminder_subject: nil)
    project.save!(validate: false)
    unredeemed_subscription(days_ago: 3)

    expect(perform).to be_empty
  end
end
