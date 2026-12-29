# frozen_string_literal: true

RSpec.describe Admin::RedemptionInvitesController do
  let(:subscription) { create(:subscription) }

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'POST create' do
    subject(:do_post) { post :create, params: { redemption_invite: { subscription_id: subscription.hashid, recipient_name: 'Rae', recipient_email: 'rae@example.com' } } }

    it 'creates the invite and emails the recipient' do
      expect { do_post }.to change(RedemptionInvite, :count).by(1).and have_enqueued_job(EmailDeliveryJob).once

      expect(subscription.reload.redemption_invite.deliveries.map(&:email)).to eq ['rae@example.com']
    end

    it 'sends nothing when there is no email' do
      expect do
        post :create, params: { redemption_invite: { subscription_id: subscription.hashid, recipient_name: 'Rae', recipient_email: '' } }
      end.not_to have_enqueued_job(EmailDeliveryJob)
    end

    it 'refuses a second invite for the subscription' do
      create(:redemption_invite, subscription: subscription)

      expect { do_post }.not_to change(RedemptionInvite, :count)
      expect(flash[:danger]).to include('already has an invite')
    end

    it 'refuses to create one once the subscription is redeemed' do
      subscription.update!(redeemer: create(:user))

      expect { do_post }.not_to change(RedemptionInvite, :count)
      expect(response).to redirect_to(admin_subscription_path(subscription))
      expect(flash[:danger]).to include('already been redeemed')
    end
  end

  describe 'GET edit' do
    render_views

    let(:redemption_invite) { create(:redemption_invite, subscription: subscription, recipient_name: 'Rae', recipient_email: 'rae@example.com') }

    it 'shows the edit form' do
      get :edit, params: { id: redemption_invite.hashid }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Update / Resend Invitation')
    end

    it 'redirects once the subscription is redeemed' do
      subscription.update!(redeemer: create(:user))

      get :edit, params: { id: redemption_invite.hashid }

      expect(response).to redirect_to(admin_subscription_path(subscription))
      expect(flash[:danger]).to include('already been redeemed')
    end
  end

  describe 'PATCH update' do
    subject(:do_patch) { patch :update, params: { id: redemption_invite.hashid, redemption_invite: update_params } }

    let(:redemption_invite) { create(:redemption_invite, subscription: subscription, recipient_name: 'Rae', recipient_email: 'rae@example.com', token: 'original_token') }
    let(:update_params) { { recipient_name: 'Sam', recipient_email: 'sam@example.com' } }

    it 'updates the recipient and returns to the subscription' do
      do_patch

      expect(redemption_invite.reload).to have_attributes(recipient_name: 'Sam', recipient_email: 'sam@example.com')
      expect(response).to redirect_to(admin_subscription_path(subscription))
    end

    it 'resets the token and emails the new address, keeping the delivery to the old one' do
      old_delivery = create(:redemption_invite_delivery, deliverable: redemption_invite, email: 'rae@example.com')

      expect { do_patch }.to have_enqueued_job(EmailDeliveryJob).once

      expect(redemption_invite.reload.token).not_to eq 'original_token'
      expect(redemption_invite.deliveries.map(&:email)).to contain_exactly('rae@example.com', 'sam@example.com')
      expect(old_delivery.reload.deliverable).to eq redemption_invite
    end

    it 'is not throttled when the invite was only just changed' do
      redemption_invite.update!(recipient_email: 'recent@example.com')

      expect { do_patch }.to change { redemption_invite.reload.recipient_email }.to('sam@example.com')
    end

    context 'when the email is cleared' do
      let(:update_params) { { recipient_name: 'Rae', recipient_email: '' } }

      it 'invalidates the link without sending anything' do
        expect { do_patch }.not_to have_enqueued_job(EmailDeliveryJob)

        expect(redemption_invite.reload.token).not_to eq 'original_token'
        expect(flash[:notice]).to include('no email sent as email was wiped')
      end
    end

    context 'when only the name changes' do
      let(:update_params) { { recipient_name: 'Sam', recipient_email: 'rae@example.com' } }

      it 'keeps the token and sends nothing' do
        expect { do_patch }.not_to have_enqueued_job(EmailDeliveryJob)

        expect(redemption_invite.reload.token).to eq 'original_token'
      end
    end

    context 'when the email is invalid' do
      render_views

      let(:update_params) { { recipient_name: 'Sam', recipient_email: 'nope' } }

      it 're-renders the form with the errors' do
        do_patch

        expect(response).to have_http_status(:unprocessable_content)
        expect(redemption_invite.reload.recipient_email).to eq 'rae@example.com'
      end
    end

    context 'when the subscription is redeemed' do
      before { subscription.update!(redeemer: create(:user)) }

      it 'does not change the invite' do
        expect { do_patch }.not_to(change { redemption_invite.reload.attributes })

        expect(response).to redirect_to(admin_subscription_path(subscription))
        expect(flash[:danger]).to include('already been redeemed')
      end
    end
  end

  describe 'POST create for a subscription which does not exist' do
    it 'responds with not found' do
      post :create, params: { redemption_invite: { subscription_id: 'NOSUCH', recipient_name: 'Rae' } }

      expect(response).to have_http_status(:not_found)
    end
  end
end
