# frozen_string_literal: true

RSpec.describe Admin::UsersController do
  render_views

  describe 'GET index' do
    let(:admin) { create(:user, admin: true) }
    let(:user) { create(:user) }

    before do
      sign_in(admin, scope: :user)

      user
    end

    it 'returns list of users' do
      get(:index)

      expect(response.body).to include(user.hashid)
    end

    it 'rejects if not admin' do
      admin.update!(admin: false)

      get(:index)

      expect(response).to have_http_status(:not_found)
    end

    context 'with can_view_post filter' do
      let(:post) { create(:post) }
      let(:viewer) { create(:user) }

      before do
        tile = create(:tile)
        create(:subscription, tile:, subscriber: viewer)
        create(:post_association, post:, postable: tile)
      end

      it 'includes users who can view the post' do
        get(:index, params: { can_view_post: post.to_param })
        expect(response.body).to include(viewer.hashid)
      end

      it 'excludes users who cannot view the post' do
        get(:index, params: { can_view_post: post.to_param })
        expect(response.body).not_to include(user.hashid)
      end
    end

    context 'with first_name filter' do
      it 'includes user with matching first name' do
        get(:index, params: { first_name: user.first_name[0..2] })
        expect(response.body).to include(user.hashid)
      end

      it 'excludes user without matching first name' do
        get(:index, params: { first_name: 'nonmatching' })
        expect(response.body).not_to include(user.hashid)
      end
    end

    context 'with last_name filter' do
      it 'includes user with matching last name' do
        get(:index, params: { last_name: user.last_name[0..2] })
        expect(response.body).to include(user.hashid)
      end

      it 'excludes user without matching last name' do
        get(:index, params: { last_name: 'nonmatching' })
        expect(response.body).not_to include(user.hashid)
      end
    end

    context 'with email filter' do
      it 'includes user with matching email' do
        get(:index, params: { email: user.email[0..2] })
        expect(response.body).to include(user.hashid)
      end

      it 'excludes user without matching email' do
        get(:index, params: { email: 'nonmatching' })
        expect(response.body).not_to include(user.hashid)
      end
    end

    context 'with stripe_customer_id filter' do
      it 'includes user with matching stripe_customer_id' do
        get(:index, params: { stripe_customer_id: user.stripe_customer_id })
        expect(response.body).to include(user.hashid)
      end

      it 'excludes user without matching stripe_customer_id' do
        get(:index, params: { stripe_customer_id: 'nonmatching' })
        expect(response.body).not_to include(user.hashid)
      end
    end

    context 'with team filter' do
      let(:team) { create(:team) }

      before do
        user.update!(team: team)
      end

      it 'includes user with matching team' do
        get(:index, params: { team: team.hashid })
        expect(response.body).to include(user.hashid)
      end

      it 'excludes user without matching team' do
        other_team = create(:team)
        get(:index, params: { team: other_team.hashid })
        expect(response.body).not_to include(user.hashid)
      end
    end

    context 'with referrer filter' do
      let(:referrer) { create(:user) }

      before do
        user.update!(referrer: referrer)
      end

      it 'includes user with matching referrer' do
        get(:index, params: { referrer: referrer.hashid })
        expect(response.body).to include(user.hashid)
      end

      it 'matches nobody for an ID which is not valid' do
        unreferred = create(:user)

        get(:index, params: { referrer: 'not-an-id' })

        expect(response.body).not_to include(unreferred.hashid)
      end

      it 'excludes user without matching referrer' do
        get(:index, params: { referrer: create(:user).hashid })
        expect(response.body).not_to include(user.hashid)
      end
    end

    context 'with redeemed_subscription_to_plot' do
      let(:plot) { create(:plot) }
      let(:tile) { create(:tile, plot: plot) }
      let(:subscription) { create(:subscription, tile: tile, redeemer: user) }

      before do
        subscription
      end

      it 'includes user who has redeemed a subscription to given plot' do
        get(:index, params: { redeemed_subscription_to_plot: [plot.hashid] })

        expect(response.body).to include(user.hashid)
      end

      it 'excludes users not subscribed' do
        subscription.destroy!

        get(:index, params: { redeemed_subscription_to_plot: [plot.hashid] })

        expect(response.body).not_to include(user.hashid)
      end

      it 'includes users whose payment is being retried' do
        subscription.update!(stripe_status: 'past_due')

        get(:index, params: { redeemed_subscription_to_plot: [plot.hashid] })

        expect(response.body).to include(user.hashid)
      end

      it 'excludes users with inactive subscriptions' do
        subscription.update!(stripe_status: 'canceled')

        get(:index, params: { redeemed_subscription_to_plot: [plot.hashid] })

        expect(response.body).not_to include(user.hashid)
      end
    end
  end

  describe 'GET index as CSV' do
    before { sign_in(create(:user, admin: true), scope: :user) }

    it 'includes usernames' do
      create(:user, username: 'hedgelayer')

      get :index, format: :csv

      expect(CSV.parse(response.body, headers: true).pluck('Username')).to include('hedgelayer')
    end
  end

  describe 'GET index search filters' do
    let(:admin) { create(:user, admin: true) }
    let!(:literal) { create(:user, first_name: 'An_na', last_name: 'Per%cent', email: 'a_b%c@example.com') }
    let!(:other) { create(:user, first_name: 'Anna', last_name: 'Percent', email: 'axbyc@example.com') }

    before { sign_in(admin, scope: :user) }

    {
      first_name: '_',
      last_name: '%',
      email: '_b%'
    }.each do |param, value|
      it "matches #{param} wildcard characters literally" do
        get(:index, params: { param => value })

        expect(response.body).to include(literal.hashid)
        expect(response.body).not_to include(other.hashid)
      end
    end
  end

  describe 'GET index matching nobody' do
    before { sign_in(create(:user, admin: true), scope: :user) }

    it 'says so without drawing an empty table' do
      get :index, params: { email: 'nobody-has-this' }

      expect(response.body).to include('No users found')
      expect(response.body).to have_no_css('table')
    end
  end
end
