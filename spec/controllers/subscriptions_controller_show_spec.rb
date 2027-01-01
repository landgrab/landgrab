# frozen_string_literal: true

RSpec.describe SubscriptionsController do
  render_views

  describe 'GET subscriptions#show' do
    subject(:do_get) do
      get :show, params: { id: subscription.hashid }
    end

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user, redeemer: user) }
    let(:project) { create(:project) }
    let(:tile) { create(:tile) }

    before do
      sign_in(user)
    end

    context 'when signed out' do
      before do
        sign_out(user)
      end

      it 'redirects to sign-in' do
        do_get

        expect(response).to redirect_to(new_user_session_path)
      end
    end

    context 'with an unredeemed subscription' do
      before do
        subscription.update(redeemer: nil)
      end

      it 'shows redemption invite form' do
        do_get

        expect(response.body).to include('Recipient name')
      end

      it 'renders accessible copy-to-clipboard feedback without a blocking alert' do
        create(:redemption_invite, subscription:)
        do_get

        expect(response.body).to include('data-clipboard-text')
        expect(response.body).to include('aria-live="polite"')
        expect(response.body).not_to include('alert(')
      end
    end

    context 'with a non-linked subscription' do
      before do
        create(:tile, plot: create(:plot, project: subscription.project))
      end

      it 'displays an option to choose a project tile' do
        do_get

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('find any tile')
      end
    end

    context 'with a non-linked subscription in a project whose newest plots are full' do
      let!(:open_plot) { create(:plot, project: subscription.project, title: 'Open Meadow') }
      let(:full_plot) { create(:plot, :elsewhere, project: subscription.project, title: 'Full Field') }

      before do
        create(:tile, plot: open_plot)
        create(:subscription, tile: create(:tile, plot: full_plot), project: subscription.project)
      end

      it 'features only plots with a tile to choose' do
        do_get

        expect(response.body).to include('Open Meadow')
        expect(response.body).not_to include('Full Field')
      end
    end

    context 'with a non-linked subscription and no tiles left' do
      it 'says there are none to choose' do
        do_get

        expect(response.body).to include('There are no tiles available to choose at the moment.')
      end
    end

    context 'with an associated tile' do
      before do
        subscription.update!(tile:)
      end

      it 'displays a link to the tile' do
        do_get

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(tile.w3w)
        expect(response.body).to include(tile_path(tile))
      end
    end

    context 'with a cancelled subscription' do
      before do
        subscription.update!(stripe_status: 'canceled') # EN-US spelling :facepalm:
      end

      it 'displays a message that the subscription is cancelled (with two Ls)' do
        do_get

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('subscription is cancelled') # EN-GB spelling :party:
      end
    end

    context 'with a running free trial from a trial referrer' do
      let(:subscription) do
        create(:subscription, subscriber: user, redeemer: user, trial_referrer: create(:user, first_name: 'Janine'),
                              trial_started_at: 1.week.ago, stripe_status: 'trialing')
      end

      it 'says it is a free trial from them' do
        do_get

        expect(response.body).to match(/Free trial\s+from Janine/)
      end
    end

    context 'with a paid subscription that started as a free trial from a trial referrer' do
      let(:subscription) do
        create(:subscription, subscriber: user, redeemer: user, trial_referrer: create(:user, first_name: 'Janine'),
                              trial_started_at: 1.month.ago, stripe_status: 'active')
      end

      it 'says it started as a free trial from them' do
        do_get

        expect(response.body).to match(/Started as a free trial\s+from Janine/)
      end
    end

    it 'offers the subscriber a way to cancel' do
      do_get

      expect(response.body).to include('Cancel Subscription')
    end

    context 'with a subscription whose first payment expired' do
      let(:subscription) { create(:subscription, subscriber: user, stripe_status: :incomplete_expired) }

      it 'does not offer to cancel it' do
        do_get

        expect(response.body).not_to include('Cancel Subscription')
      end
    end

    context 'with an externally paid subscription' do
      let(:subscription) { create(:subscription, subscriber: user, stripe_id: "#{Subscription::EXTERNALLY_PAID_PREFIX}123") }

      it 'does not offer to cancel it' do
        do_get

        expect(response.body).not_to include('Cancel Subscription')
      end
    end

    context 'with a gifted subscription redeemed by the user' do
      let(:subscription) { create(:subscription, subscriber: create(:user), redeemer: user) }

      it 'does not offer to cancel it' do
        do_get

        expect(response.body).not_to include('Cancel Subscription')
      end
    end

    it 'says nothing about a trial for an ordinary subscription' do
      do_get

      expect(response.body).not_to include('free trial from')
    end
  end

  describe 'a subscription whose last payment failed' do
    let(:user) { create(:user) }

    before { sign_in(user) }

    it 'asks the subscriber to update their payment details' do
      subscription = create(:subscription, subscriber: user, redeemer: user, stripe_status: :past_due)

      get :show, params: { id: subscription.hashid }

      expect(response.body).to include('Your last payment failed', 'Update payment details')
    end

    it 'does not ask someone who was gifted the subscription' do
      subscription = create(:subscription, subscriber: create(:user), redeemer: user, stripe_status: :past_due)

      get :show, params: { id: subscription.hashid }

      expect(response.body).not_to include('Your last payment failed')
    end
  end
end
