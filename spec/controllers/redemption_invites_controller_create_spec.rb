# frozen_string_literal: true

RSpec.describe RedemptionInvitesController do
  describe 'POST redemption_invites#create' do
    subject(:do_post) do
      post :create, params: { redemption_invite: redemption_invite_params }
    end

    let(:redemption_invite_params) do
      {
        subscription_id: subscription.hashid,
        recipient_name: 'Mr Recipient',
        recipient_email: 'recipient@example.com'
      }
    end

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user) }

    before do
      sign_in(user)
    end

    it 'creates a redemption invite with correct data' do
      expect { do_post }.to change(RedemptionInvite, :count).by(1)

      ri = RedemptionInvite.last
      expect(ri.subscription_id).to eq subscription.id
      expect(ri.recipient_name).to eq 'Mr Recipient'
      expect(ri.recipient_email).to eq 'recipient@example.com'
    end

    it 'redirects to the subscription' do
      do_post

      expect(response).to redirect_to(subscription_path(subscription))
    end

    it 'records and queues the invite email' do
      expect { do_post }.to have_enqueued_job(EmailDeliveryJob).once

      expect(RedemptionInvite.last.deliveries.map(&:email)).to eq ['recipient@example.com']
    end

    it 'says the invite is being emailed' do
      do_post

      expect(flash[:notice]).to eq('Invite successfully created. We are emailing it to them now.')
    end

    context 'when the subscription has already been redeemed' do
      let(:subscription) { create(:subscription, subscriber: user, redeemer: user) }

      it 'does not create an invite or queue an email' do
        expect { do_post }.not_to have_enqueued_job(EmailDeliveryJob)
        expect(RedemptionInvite.count).to eq 0
      end

      it 'says why' do
        do_post

        expect(response).to redirect_to(subscription_path(subscription))
        expect(flash[:danger]).to include('already been redeemed')
      end
    end

    context 'without a recipient email' do
      let(:redemption_invite_params) { super().merge(recipient_email: '') }

      it 'does not queue an email' do
        expect { do_post }.not_to have_enqueued_job(EmailDeliveryJob)
        expect(EmailDelivery.count).to eq 0
      end

      it 'says to share the link, as no email was sent' do
        do_post

        expect(flash[:notice]).to eq('Invite successfully created. No email was sent, so share the link below with them.')
      end
    end

    context 'when the subscription belongs to another user' do
      let(:subscription) { create(:subscription, subscriber: create(:user)) }

      it 'responds with not found' do
        do_post

        expect(response).to have_http_status(:not_found)
      end

      it 'does not create an invite' do
        expect { do_post }.not_to(change { RedemptionInvite.where(subscription_id: subscription.id).count })
      end

      it 'does not queue an email' do
        expect { do_post }.not_to have_enqueued_job(EmailDeliveryJob)
      end

      it 'does not reveal that the subscription already has an invite' do
        create(:redemption_invite, subscription:)

        do_post

        expect(response).to have_http_status(:not_found)
        expect(flash[:danger]).to be_nil
      end
    end

    context 'when signed out' do
      before do
        sign_out(user)
      end

      it 'redirects to sign-in' do
        do_post

        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end
end
