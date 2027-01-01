# frozen_string_literal: true

RSpec.describe SubscriptionsController do
  render_views

  describe 'GET subscriptions#index' do
    subject(:do_get) do
      get :index
    end

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user) }
    let(:project) { create(:project) }
    let(:tile) { create(:tile) }

    before do
      # The seeded project (from db:setup) must not count towards the projects each example creates
      Project.find_each { |seeded| seeded.update!(public: false) }
      sign_in(user)
    end

    context 'when signed out' do
      before do
        sign_out(user)
        create(:price, project:, amount_display: '£5 / month')
      end

      it 'shows the sole public project\'s prices without a sign-in' do
        do_get

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('£5 / month')
      end
    end

    context 'with one public project' do
      before do
        project.update!(public: true)
        create(:price, project:, amount_display: '£5 / month')
      end

      it 'shows its prices directly, with no dropdown' do
        do_get

        expect(response.body).to include('£5 / month')
        expect(response.body).not_to include('Choose a project')
      end
    end

    context 'with a public project without prices' do
      before { project.update!(public: true) }

      it 'does not invite people to subscribe now' do
        do_get

        expect(response.body).to include('There is no subscription pricing defined')
        expect(response.body).not_to include('Subscribe now')
      end
    end

    context 'with several public projects' do
      let(:other_project) { create(:project, title: 'Other Project', public: true) }

      before do
        project.update!(public: true)
        create(:price, project:, amount_display: '£5 / month')
        create(:price, project: other_project, amount_display: '£9 / month')
      end

      it 'offers a dropdown of them and no prices until one is chosen' do
        get :index

        expect(response.body).to include('Choose a project')
        expect(response.body).to include(other_project.title)
        expect(response.body).not_to include('£5 / month')
      end

      it 'shows the prices of the project passed by slug' do
        get :index, params: { project: other_project.slug }

        expect(response.body).to include('£9 / month')
        expect(response.body).not_to include('£5 / month')
      end

      it 'accepts a hashid' do
        get :index, params: { project: other_project.hashid }

        expect(response.body).to include('£9 / month')
      end

      it 'ignores a non-public project' do
        private_project = create(:project, public: false)
        create(:price, project: private_project, amount_display: '£1 / month')

        get :index, params: { project: private_project.slug }

        expect(response.body).not_to include('£1 / month')
      end

      it 'ignores an unknown project' do
        get :index, params: { project: 'nope' }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Choose a project')
      end
    end

    context 'with subscriptions in several projects' do
      let(:zebra) { create(:project, title: 'Zebra Project') }
      let(:aardvark) { create(:project, title: 'Aardvark Project') }

      before do
        create(:subscription, subscriber: user, project: zebra)
        create(:subscription, subscriber: user, project: aardvark)
      end

      it 'groups them under their projects, alphabetically' do
        do_get

        expect(response.body).to include(project_path(zebra), project_path(aardvark))
        expect(response.body.index('Aardvark Project')).to be < response.body.index('Zebra Project')
      end
    end

    context 'with a redeemed but unlinked subscription' do
      before do
        subscription.update!(redeemer: user)
        project
      end

      it 'displays the unallocated subscription' do
        do_get

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Unallocated subscription')
        expect(response.body).to include(subscription_path(subscription))
      end
    end

    context 'with a redeemed subscription' do
      before do
        subscription.update!(tile:)
      end

      it 'displays a link to the tile' do
        do_get

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("///#{tile.w3w}")
      end
    end
  end

  describe 'choosing a tile from the list' do
    let(:user) { create(:user) }
    let(:invitation) { 'Find a tile you like!' }

    before { sign_in(user) }

    it 'is offered for a redeemed subscription without a tile' do
      create(:subscription, subscriber: user, redeemer: user)

      get :index

      expect(response.body).to include(invitation)
    end

    it 'is not offered for a subscription which has not been redeemed' do
      create(:subscription, subscriber: user)

      get :index

      expect(response.body).not_to include(invitation)
    end

    it 'is not offered for a cancelled subscription' do
      create(:subscription, subscriber: user, redeemer: user, stripe_status: :canceled)

      get :index

      expect(response.body).not_to include(invitation)
    end
  end
end
