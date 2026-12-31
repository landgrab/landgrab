# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TileReminderJob do
  include ActiveJob::TestHelper

  let(:project) { create(:project, tile_reminder_subject: 'Pick a tile', tile_reminder_body: 'Come and choose one') }
  let(:redeemer) { create(:user) }

  def redeemed_subscription(days_ago:, **attrs)
    create(:subscription, project:, redeemer:, redeemed_at: days_ago.days.ago - 1.hour, **attrs)
  end

  def perform
    described_class.perform_now
    TileReminderDelivery.all
  end

  [3, 10, 30].each do |days|
    it "queues a reminder for a redeemer who has not chosen a tile #{days} days after redeeming" do
      subscription = redeemed_subscription(days_ago: days)

      expect { described_class.perform_now }.to have_enqueued_job(EmailDeliveryJob).once
      expect(TileReminderDelivery.all).to contain_exactly(
        have_attributes(deliverable: subscription, user: redeemer, reminder_days: days, sent_at: nil)
      )
    end
  end

  it 'makes up for a missed run within the catch-up window' do
    redeemed_subscription(days_ago: 5)

    expect(perform.map(&:reminder_days)).to eq [3]
  end

  it 'does not remind between reminders, or long after one became due' do
    [1, 7, 14, 25, 34].each { |days| redeemed_subscription(days_ago: days) }

    expect(perform).to be_empty
  end

  it 'does not queue the same reminder twice' do
    redeemed_subscription(days_ago: 3)
    described_class.perform_now

    expect { described_class.perform_now }.not_to change(TileReminderDelivery, :count)
  end

  it 'does not queue an earlier reminder once a later one has been sent' do
    subscription = redeemed_subscription(days_ago: 3)
    create(:tile_reminder_delivery, deliverable: subscription, user: redeemer, metadata: { reminder_days: 10 })

    expect { described_class.perform_now }.not_to change(TileReminderDelivery, :count)
  end

  it 'still reminds others after a reminded subscription has been deleted' do
    deleted = redeemed_subscription(days_ago: 3)
    create(:tile_reminder_delivery, deliverable: deleted, user: redeemer, metadata: { reminder_days: 3 })
    deleted.destroy!
    redeemed_subscription(days_ago: 3)

    expect { described_class.perform_now }.to have_enqueued_job(EmailDeliveryJob).once
  end

  it 'queues a later reminder after an earlier one' do
    subscription = redeemed_subscription(days_ago: 10)
    create(:tile_reminder_delivery, deliverable: subscription, user: redeemer, metadata: { reminder_days: 3 })

    expect(perform.map(&:reminder_days)).to contain_exactly(3, 10)
  end

  it 'does not remind once a tile has been chosen' do
    redeemed_subscription(days_ago: 3, tile: create(:tile))

    expect(perform).to be_empty
  end

  it 'does not remind when the subscription is no longer usable' do
    redeemed_subscription(days_ago: 3, stripe_status: 'canceled')

    expect(perform).to be_empty
  end

  it 'does not remind when nobody has redeemed the subscription' do
    create(:subscription, project:, redeemer: nil, created_at: 3.days.ago - 1.hour)

    expect(perform).to be_empty
  end

  it 'does not remind for a project without a message' do
    project.assign_attributes(tile_reminder_body: '')
    project.save!(validate: false)
    redeemed_subscription(days_ago: 3)

    expect(perform).to be_empty
  end

  it 'does not remind for a project without a subject' do
    project.assign_attributes(tile_reminder_subject: nil)
    project.save!(validate: false)
    redeemed_subscription(days_ago: 3)

    expect(perform).to be_empty
  end
end
