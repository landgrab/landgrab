# frozen_string_literal: true

require 'rails_helper'

RSpec.describe RedemptionReminderDelivery do
  let(:project) do
    create(:project, redemption_reminder_subject: 'Redeem your tile', redemption_reminder_body: 'Redeem it or gift it')
  end
  let(:subscriber) { create(:user) }
  let(:subscription) { create(:subscription, project:, subscriber:, redeemer: nil) }
  let(:delivery) { create(:redemption_reminder_delivery, deliverable: subscription, user: subscriber) }

  describe '#skip_reason' do
    it 'is nil while the reminder is still wanted' do
      expect(delivery.skip_reason).to be_nil
    end

    it 'notes the subscription has been redeemed' do
      subscription.update!(redeemer: create(:user))

      expect(delivery.skip_reason).to eq 'The subscription has already been redeemed'
    end

    it 'notes the subscription has since been sent as a gift' do
      create(:redemption_invite, subscription:, recipient_email: 'gift@example.com')

      expect(delivery.skip_reason).to eq 'The subscription has been sent as a gift'
    end

    it 'notes the subscription is no longer usable' do
      subscription.update!(stripe_status: 'canceled')

      expect(delivery.skip_reason).to eq 'The subscription is no longer usable'
    end

    it 'notes the subscriber has changed' do
      subscription.update!(subscriber: create(:user))

      expect(delivery.skip_reason).to eq 'The subscription has a different subscriber now'
    end

    it 'notes the project stopped sending reminders' do
      project.assign_attributes(redemption_reminder_subject: '')
      project.save!(validate: false)

      expect(delivery.skip_reason).to eq 'The project no longer sends redemption reminders'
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
