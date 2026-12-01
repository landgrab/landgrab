# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TileReminderJob do
  include ActiveJob::TestHelper

  let(:project) { create(:project, tile_reminder_subject: 'Pick a tile', tile_reminder_body: 'Come and choose one') }
  let(:redeemer) { create(:user) }

  def redeemed_subscription(days_ago:, **attrs)
    create(:subscription, project:, redeemer:, redeemed_at: days_ago.days.ago - 1.hour, **attrs)
  end

  [3, 10, 30].each do |days|
    it "reminds a redeemer who has not chosen a tile #{days} days after redeeming" do
      subscription = redeemed_subscription(days_ago: days)

      expect { described_class.perform_now }
        .to have_enqueued_mail(TileReminderMailer, :reminder).with(params: { subscription: }, args: [])
    end
  end

  it 'does not remind on other days' do
    [1, 5, 11, 31].each { |days| redeemed_subscription(days_ago: days) }

    expect { described_class.perform_now }.not_to have_enqueued_mail(TileReminderMailer)
  end

  it 'does not remind once a tile has been chosen' do
    redeemed_subscription(days_ago: 3, tile: create(:tile))

    expect { described_class.perform_now }.not_to have_enqueued_mail(TileReminderMailer)
  end

  it 'does not remind when the subscription is no longer usable' do
    redeemed_subscription(days_ago: 3, stripe_status: 'canceled')

    expect { described_class.perform_now }.not_to have_enqueued_mail(TileReminderMailer)
  end

  it 'does not remind when nobody has redeemed the subscription' do
    create(:subscription, project:, redeemer: nil, created_at: 3.days.ago - 1.hour)

    expect { described_class.perform_now }.not_to have_enqueued_mail(TileReminderMailer)
  end

  it 'does not remind for a project without a message' do
    project.update!(tile_reminder_body: '')
    redeemed_subscription(days_ago: 3)

    expect { described_class.perform_now }.not_to have_enqueued_mail(TileReminderMailer)
  end

  it 'does not remind for a project without a subject' do
    project.update!(tile_reminder_subject: nil)
    redeemed_subscription(days_ago: 3)

    expect { described_class.perform_now }.not_to have_enqueued_mail(TileReminderMailer)
  end
end
