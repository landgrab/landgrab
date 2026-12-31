# frozen_string_literal: true

RSpec.describe StripeSubscriptionCreateOrRefreshJob do
  subject(:job) { described_class.new }

  let(:user) { create(:user, stripe_customer_id: 'cus_abc123') }
  let(:tile) { create(:tile) }
  let(:project) { create(:project) }
  let(:subscription_stripe_id) { 'sub_123' }

  describe '#perform' do
    subject(:perform) { job.perform(subscription_stripe_id) }

    let(:subscription_body) { stripe_fixture('subscriptions/success') }

    before do
      user

      subscription_body[:metadata][:project] = project.hashid
    end

    context 'with no metadata set' do
      before do
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'creates a new subscription' do
        expect { perform }.to change(Subscription, :count).by(1)
      end

      it 'sets the subscriber' do
        subscription = perform

        expect(subscription.subscriber).to eq(user)
      end
    end

    context 'when redemption_mode set to SELF in metadata' do
      before do
        subscription_body[:metadata][:redemption_mode] = 'self'
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'sets the redeemer on the subscription' do
        subscription = perform

        expect(subscription.redeemer).to eq user
      end
    end

    context 'when the subscription started as a free trial from a trial referrer' do
      let(:referrer) { create(:user) }

      before do
        subscription_body[:metadata][:trial_referrer] = referrer.hashid
        subscription_body[:trial_start] = 1_700_000_000
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'records when the trial started and who it was from' do
        subscription = perform

        expect(subscription).to have_attributes(trial_referrer: referrer, trial_started_at: Time.zone.at(1_700_000_000), free_trial?: true)
      end

      it 'keeps the trial referrer when the subscription is refreshed' do
        perform
        subscription_body[:metadata][:trial_referrer] = create(:user).hashid

        expect(job.class.new.perform(subscription_stripe_id).trial_referrer).to eq referrer
      end
    end

    context 'when the subscription starts as a free trial with no redemption mode' do
      before do
        subscription_body[:trial_start] = 1_700_000_000
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'is redeemed by its subscriber, as a free trial cannot be gifted' do
        expect(perform.redeemer).to eq user
      end

      it 'leaves an existing trial subscription with no redeemer alone when refreshed' do
        subscription = create(:subscription, stripe_id: subscription_stripe_id, subscriber: user, redeemer: nil)

        expect(job.perform(subscription_stripe_id)).to have_attributes(id: subscription.id, redeemer: nil)
      end
    end

    context 'when the subscription did not start as a free trial' do
      before { stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body) }

      it 'records no trial' do
        expect(perform).to have_attributes(trial_referrer: nil, trial_started_at: nil, free_trial?: false)
      end

      it 'is not redeemed until its subscriber chooses' do
        expect(perform.redeemer).to be_nil
      end
    end

    context 'with no project in metadata' do
      before do
        create(:project) # a project that must not be guessed
        subscription_body[:metadata].delete(:project)
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'refuses to guess a project' do
        expect { perform }.to raise_error(ActiveRecord::RecordInvalid, /Project must exist/)
      end

      it 'does not create a subscription' do
        expect { suppress(ActiveRecord::RecordInvalid) { perform } }.not_to change(Subscription, :count)
      end
    end

    context 'when the project sends subscription confirmations' do
      include ActiveSupport::Testing::TimeHelpers

      let(:project) { create(:project, subscription_confirmation_subject: 'Thanks', subscription_confirmation_body: 'Welcome aboard') }

      before { stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body) }

      it 'queues the confirmation for the new subscription to send after the delay' do
        freeze_time do
          expect { perform }.to have_enqueued_job(EmailDeliveryJob).at(SubscriptionConfirmationDelivery::SEND_DELAY.from_now)
        end
      end

      it 'records one confirmation delivery to the subscriber' do
        subscription = perform

        expect(subscription.subscription_confirmation_deliveries).to contain_exactly(have_attributes(user:))
      end

      it 'does not queue another when the subscription is refreshed' do
        perform

        expect { described_class.new.perform(subscription_stripe_id) }.not_to have_enqueued_job(EmailDeliveryJob)
      end
    end

    context 'when the project sends no subscription confirmations' do
      before { stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body) }

      it 'queues nothing' do
        expect { perform }.not_to have_enqueued_job(EmailDeliveryJob)
      end
    end

    context 'with project set in metadata' do
      before do
        subscription_body[:metadata][:project] = project.hashid
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'sets the project on the subscription' do
        subscription = perform

        expect(subscription.project).to eq project
      end
    end

    context 'with tile set in metadata' do
      before do
        subscription_body[:metadata][:tile] = tile.hashid
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'sets the tile on the subscription' do
        subscription = perform

        expect(subscription.tile).to eq tile
      end

      it 'does not set tile if tile already linked to another subscription' do
        create(:subscription, tile:)

        subscription = perform

        expect(subscription.tile).to be_nil
      end

      it 'sets the tile if its previous subscription was cancelled' do
        create(:subscription, tile:, stripe_status: :canceled)

        expect(perform.tile).to eq tile
        expect(tile.reload.latest_subscription).to eq Subscription.find_by!(stripe_id: subscription_stripe_id)
      end
    end

    context 'with existing subscription for current user' do
      let(:existing_subscription) { create(:subscription, subscriber: user, stripe_id: subscription_stripe_id) }

      before do
        existing_subscription

        subscription_body[:metadata][:tile] = tile.hashid
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'does not create a new subscription' do
        expect { perform }.not_to change(Subscription, :count)
      end

      it 'updates the tile (for example)' do
        expect { perform }.to change { existing_subscription.reload.tile }.to(tile)
      end
    end

    context 'when the subscription is created concurrently after the lookup missed it' do
      let(:existing_subscription) { create(:subscription, subscriber: user, stripe_id: subscription_stripe_id) }

      before do
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
        existing_subscription

        # Simulate the first lookup running before the other job committed its insert:
        # it misses the existing row and hands back an unsaved copy instead
        first_lookup = true
        allow(Subscription).to receive(:create_with).and_wrap_original do |original, *args, **kwargs|
          relation = original.call(*args, **kwargs)
          if first_lookup
            first_lookup = false
            allow(relation).to receive(:find_or_create_by) { |attributes| relation.new(attributes) }
          end
          relation
        end
      end

      it 'refreshes the existing subscription instead of failing' do
        expect(perform).to eq existing_subscription
      end

      it 'does not create a duplicate' do
        expect { perform }.not_to change(Subscription, :count)
      end
    end

    context 'with existing subscription for a different user' do
      let(:existing_subscription) { create(:subscription, subscriber: create(:user), stripe_id: subscription_stripe_id) }

      before do
        stub_stripe_api(:get, 200, "subscriptions/#{subscription_stripe_id}", subscription_body)
      end

      it 'updates the existing subscription subscriber' do
        expect { perform }.to change { existing_subscription.reload.subscriber }.to(user)
      end
    end
  end
end
