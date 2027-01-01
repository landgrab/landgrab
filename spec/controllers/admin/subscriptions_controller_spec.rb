# frozen_string_literal: true

RSpec.describe Admin::SubscriptionsController do
  render_views

  let(:subscription) { create(:subscription, subscriber:, redeemer:) }

  describe 'GET subscriptions#index as CSV' do
    subject(:do_get) { get :index, format: :csv }

    let(:subscriber) { create(:user) }
    let(:redeemer) { create(:user) }

    before do
      sign_in(create(:user, admin: true), scope: :user)
    end

    it 'exports a header row and one row per subscription' do
      subscription

      do_get

      rows = CSV.parse(response.body)
      expect(rows.map(&:first)).to eq(['Subscription ID', subscription.hashid])
    end
  end

  describe 'GET subscriptions#index project' do
    let(:subscriber) { create(:user) }
    let(:redeemer) { nil }

    before do
      sign_in(create(:user, admin: true), scope: :user)
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
      subscription.project.update!(title: 'Meadow Project')
    end

    it 'shows the project in the list' do
      get :index

      expect(response.body).to have_link('Meadow Project', href: admin_project_path(subscription.project))
    end

    it 'includes the project in the CSV' do
      get :index, format: :csv

      expect(CSV.parse(response.body, headers: true).first['Project']).to eq('Meadow Project')
    end
  end

  describe 'GET subscriptions#show invite' do
    subject(:do_get) { get :show, params: { id: subscription.hashid } }

    let(:subscriber) { create(:user) }
    let(:redeemer) { nil }

    before do
      sign_in(create(:user, admin: true), scope: :user)
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    end

    it 'lists the reminder and confirmation emails for the subscription' do
      create(:tile_reminder_delivery, deliverable: subscription, email: 'tile@example.com')
      create(:subscription_confirmation_delivery, deliverable: subscription, email: 'confirmed@example.com')

      do_get

      expect(response.body).to include('tile@example.com', 'confirmed@example.com')
    end

    it 'offers to create an invite when there is none' do
      do_get

      expect(response.body).to include('No invite has yet been created', 'Create / Send Invitation')
    end

    context 'with an invite' do
      let(:invite) { create(:redemption_invite, subscription: subscription, recipient_name: 'Rae', recipient_email: 'rae@example.com') }

      before do
        create(:redemption_invite_delivery, deliverable: invite, email: 'old@example.com')
        create(:redemption_invite_delivery, deliverable: invite, email: 'rae@example.com')
      end

      it 'shows the recipient, an edit link and the emails sent to every address' do
        do_get

        expect(response.body).to include('Rae', 'rae@example.com', 'old@example.com', edit_admin_redemption_invite_path(invite))
        expect(response.body).not_to include('Create / Send Invitation')
      end
    end

    context 'when redeemed' do
      let(:redeemer) { create(:user) }

      let!(:invite) { create(:redemption_invite, subscription: subscription) }

      it 'shows no edit link' do
        do_get

        expect(response.body).to include('Already Redeemed')
        expect(response.body).not_to include(edit_admin_redemption_invite_path(invite))
      end
    end
  end

  describe 'PATCH subscriptions#update' do
    subject(:do_patch) do
      patch :update, params: { id: subscription.hashid, subscription: subscription_params }
    end

    let(:auth_user) { create(:user, admin: true) }
    let(:tile) { create(:tile) }
    let(:another_tile) { create(:tile) }

    let(:subscription_params) { {} }

    let(:subscriber) { create(:user) }
    let(:redeemer) { create(:user) }

    before do
      sign_in(auth_user, scope: :user)
    end

    context 'when not an admin' do
      before do
        auth_user.update!(admin: false)
      end

      it 'returns not found error' do
        do_patch

        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when signed out' do
      before do
        sign_out(auth_user)
      end

      it 'redirects to sign-in' do
        do_patch

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    it 'updates the subscription subscriber' do
      subscription_params[:subscriber_id] = redeemer.hashid

      expect { do_patch }.to change { subscription.reload.subscriber_id }.from(subscriber.id).to(redeemer.id)
    end

    it 'updates the subscription redeemer' do
      subscription_params[:redeemer_id] = subscriber.hashid

      expect { do_patch }.to change { subscription.reload.redeemer_id }.from(redeemer.id).to(subscriber.id)
    end

    it 'updates the subscription tile' do
      subscription_params[:tile_id] = tile.hashid

      expect { do_patch }.to change { subscription.reload.tile_id }.from(nil).to(tile.id)
    end

    it 'sets the latest_subscription on newly assigned tile' do
      subscription_params[:tile_id] = tile.hashid

      expect { do_patch }.to change { tile.reload.latest_subscription_id }.from(nil).to(subscription.id)
    end

    context 'when an ID matches no record' do
      render_views

      before do
        subscription_params[:subscriber_id] = 'UNKNOWN1'
        subscription_params[:redeemer_id] = subscriber.hashid
      end

      it 'keeps the current values' do
        expect { do_patch }.not_to(change { subscription.reload.attributes.slice('subscriber_id', 'redeemer_id') })
      end

      it 'shows the form again' do
        do_patch

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include('Subscriber not found: UNKNOWN1')
      end
    end

    context 'when the subscription keeps the tile it already has' do
      before do
        subscription.update!(tile:)
        subscription_params[:tile_id] = tile.hashid
        subscription_params[:redeemer_id] = subscriber.hashid
      end

      it 'saves the other changes' do
        expect { do_patch }.to change { subscription.reload.redeemer_id }.from(redeemer.id).to(subscriber.id)
      end
    end

    context 'when setting a tile that is already linked to another subscription' do
      let(:other_subscription) { create(:subscription, tile:) }

      before do
        other_subscription
        subscription_params[:tile_id] = tile.hashid
      end

      it 'does not update the subscription tile' do
        expect { do_patch }.not_to(change { subscription.reload.tile_id })
      end

      it 'returns an error' do
        do_patch

        expect(response.body).to include('Tile is unavailable')
      end

      it 'allows update if the other subscription was cancelled' do
        other_subscription.update!(stripe_status: :canceled)

        expect { do_patch }.to(change { subscription.reload.tile_id })
      end
    end

    context 'when unsetting the tile for which this subscription was the latest_subscription' do
      before do
        subscription.update!(tile:)
        subscription_params[:tile_id] = nil
        tile.update!(latest_subscription: subscription)
      end

      it 'wipes the subscription tile' do
        expect { do_patch }.to(change { subscription.reload.tile_id }.from(tile.id).to(nil))
      end

      it 'wipes the latest_subscription value on the tile' do
        expect { do_patch }.to(change { tile.reload.latest_subscription_id }.from(subscription.id).to(nil))
      end

      it 'sets the latest_subscription on the wiped tile to the next latest associated subscription' do
        another_subscription = create(:subscription, tile:)
        subscription_params[:tile_id] = nil
        tile.update!(latest_subscription: subscription)

        expect { do_patch }.to(change { tile.reload.latest_subscription_id }.from(subscription.id).to(another_subscription.id))
      end
    end

    context 'when changing the tile from one where this subscription was the latest_subscription' do
      before do
        another_tile
        subscription.update!(tile:)
        subscription_params[:tile_id] = another_tile.hashid
        tile.update!(latest_subscription: subscription)
      end

      it 'assigns new subscription tile' do
        expect { do_patch }.to(change { subscription.reload.tile_id }.from(tile.id).to(another_tile.id))
      end

      it 'wipes the latest_subscription value on the old tile' do
        expect { do_patch }.to(change { tile.reload.latest_subscription_id }.from(subscription.id).to(nil))
      end

      it 'sets the latest_subscription value on the new tile' do
        expect { do_patch }.to(change { another_tile.reload.latest_subscription_id }.from(nil).to(subscription.id))
      end
    end
  end

  describe 'GET subscriptions#index stripe_id filter' do
    let(:subscriber) { create(:user) }
    let!(:matching) { create(:subscription, tile: create(:tile), subscriber:, stripe_id: 'sub_abc123') }

    before do
      sign_in(create(:user, admin: true), scope: :user)
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    end

    it 'matches a substring' do
      get :index, params: { stripe_id: 'abc' }

      expect(response.body).to include(matching.hashid)
    end

    %w[% a_c].each do |wildcard|
      it "does not treat #{wildcard} as a wildcard" do
        get :index, params: { stripe_id: wildcard }

        expect(response.body).not_to include(matching.hashid)
      end
    end
  end

  describe 'GET subscriptions#index filters' do
    let(:subscriber) { create(:user) }
    let(:redeemer) { create(:user) }
    let!(:active_subscription) { create(:subscription, subscriber:, redeemer:, stripe_status: :active) }
    let!(:canceled_subscription) { create(:subscription, subscriber: create(:user), redeemer: create(:user), stripe_status: :canceled) }
    let!(:blank_subscription) do
      create(:subscription, subscriber: create(:user), redeemer: create(:user)).tap { |sub| sub.update_column(:stripe_status, nil) } # rubocop:disable Rails/SkipsModelValidations
    end

    before do
      sign_in(create(:user, admin: true), scope: :user)
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    end

    it 'filters by stripe_status' do
      get :index, params: { stripe_status: %w[active] }

      expect(response.body).to include(active_subscription.hashid)
      expect(response.body).not_to include(canceled_subscription.hashid, blank_subscription.hashid)
    end

    it 'filters by several stripe_status values, ignoring the empty option' do
      get :index, params: { stripe_status: ['', 'active', 'canceled'] }

      expect(response.body).to include(active_subscription.hashid, canceled_subscription.hashid)
      expect(response.body).not_to include(blank_subscription.hashid)
    end

    it 'filters by a BLANK stripe_status' do
      get :index, params: { stripe_status: %w[BLANK] }

      expect(response.body).to include(blank_subscription.hashid)
      expect(response.body).not_to include(active_subscription.hashid, canceled_subscription.hashid)
    end

    it 'filters by subscriber' do
      get :index, params: { subscriber_id: subscriber.hashid }

      expect(response.body).to include(active_subscription.hashid)
      expect(response.body).not_to include(canceled_subscription.hashid)
    end

    it 'filters by redeemer' do
      get :index, params: { redeemer_id: redeemer.hashid }

      expect(response.body).to include(active_subscription.hashid)
      expect(response.body).not_to include(canceled_subscription.hashid)
    end
  end

  describe 'GET show refresh control' do
    render_views

    before do
      sign_in(create(:user, admin: true), scope: :user)
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with('STRIPE_DASHBOARD_URL').and_return('https://dashboard.stripe.com/test')
    end

    it 'refreshes from Stripe with a POST rather than by following a link' do
      subscription = create(:subscription)

      get :show, params: { id: subscription.hashid }

      path = refresh_admin_subscription_path(subscription)
      expect(response.body).to have_css("form[method='post'][action='#{path}'] button", text: 'refresh')
      expect(response.body).to have_no_link(href: path)
    end
  end
end
