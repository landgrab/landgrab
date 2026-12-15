# frozen_string_literal: true

require 'rails_helper'

RSpec.describe TileReminderDelivery do
  let(:project) { create(:project, tile_reminder_subject: 'Pick a tile', tile_reminder_body: 'Come and choose one') }
  let(:redeemer) { create(:user) }
  let(:subscription) { create(:subscription, project:, redeemer:) }
  let(:delivery) { create(:tile_reminder_delivery, deliverable: subscription, user: redeemer) }

  describe '#skip_reason' do
    it 'is nil while the reminder is still wanted' do
      expect(delivery.skip_reason).to be_nil
    end

    it 'notes a tile has been chosen' do
      subscription.update!(tile: create(:tile))

      expect(delivery.skip_reason).to eq 'A tile has already been chosen'
    end

    it 'notes the subscription is no longer usable' do
      subscription.update!(stripe_status: 'canceled')

      expect(delivery.skip_reason).to eq 'The subscription is no longer usable'
    end

    it 'notes the redeemer has changed' do
      subscription.update!(redeemer: create(:user))

      expect(delivery.skip_reason).to eq 'The subscription has a different redeemer now'
    end

    it 'notes the project stopped sending reminders' do
      project.assign_attributes(tile_reminder_subject: '')
      project.save!(validate: false)

      expect(delivery.skip_reason).to eq 'The project no longer sends tile reminders'
    end

    it 'notes the subscription no longer exists' do
      delivery.update!(deliverable: nil)

      expect(delivery.skip_reason).to eq 'The subscription no longer exists'
    end
  end

  it 'survives its subscription being deleted' do
    delivery
    subscription.destroy!

    expect(described_class.find(delivery.id).deliverable_id).to be_nil
  end
end
