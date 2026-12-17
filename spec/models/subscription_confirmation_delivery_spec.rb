# frozen_string_literal: true

require 'rails_helper'

RSpec.describe SubscriptionConfirmationDelivery do
  include ActiveSupport::Testing::TimeHelpers

  let(:project) { create(:project, subscription_confirmation_subject: 'Thanks', subscription_confirmation_body: 'Welcome aboard') }
  let(:subscriber) { create(:user) }
  let(:subscription) { create(:subscription, project:, subscriber:) }
  let(:delivery) { create(:subscription_confirmation_delivery, deliverable: subscription, user: subscriber) }

  describe '.queue_for' do
    it 'records a delivery to the subscriber' do
      expect { described_class.queue_for(subscription) }
        .to change { subscription.subscription_confirmation_deliveries.where(user: subscriber).count }.by(1)
    end

    it 'sends it after the delay' do
      freeze_time do
        expect { described_class.queue_for(subscription) }.to have_enqueued_job(EmailDeliveryJob).at(SubscriptionConfirmationDelivery::SEND_DELAY.from_now)
      end
    end

    it 'records nothing when the project sends no confirmations' do
      project.assign_attributes(subscription_confirmation_subject: '', subscription_confirmation_body: '')
      project.save!

      expect { described_class.queue_for(subscription) }.not_to change(described_class, :count)
    end
  end

  describe '#skip_reason' do
    it 'is nil while the confirmation is still wanted' do
      expect(delivery.skip_reason).to be_nil
    end

    it 'is nil once the subscription is a trial that has been redeemed' do
      subscription.update!(stripe_status: 'trialing', redeemer: subscriber)

      expect(delivery.skip_reason).to be_nil
    end

    it 'notes the subscription is no longer usable' do
      subscription.update!(stripe_status: 'canceled')

      expect(delivery.skip_reason).to eq 'The subscription is no longer usable'
    end

    it 'notes the subscriber has changed' do
      subscription.update!(subscriber: create(:user))

      expect(delivery.skip_reason).to eq 'The subscription has a different subscriber now'
    end

    it 'notes the project stopped sending confirmations' do
      project.assign_attributes(subscription_confirmation_subject: '')
      project.save!(validate: false)

      expect(delivery.skip_reason).to eq 'The project no longer sends subscription confirmations'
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
