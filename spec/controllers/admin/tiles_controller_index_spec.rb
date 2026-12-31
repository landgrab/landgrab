# frozen_string_literal: true

RSpec.describe Admin::TilesController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    Tile.delete_all
  end

  describe 'GET index searching by w3w address' do
    let!(:match) { create(:tile, w3w: 'filled.count.soap') }
    let!(:other) { create(:tile, w3w: 'apple.mango.plum') }

    it 'finds the tile from a full address pasted with slashes, capitals and spaces' do
      get :index, params: { w3w: ' ///Filled.Count.Soap ' }

      expect(response.body).to include(admin_tile_path(match))
      expect(response.body).not_to include(admin_tile_path(other))
    end
  end

  describe 'GET index of subscribed tiles' do
    it 'links each subscriber to their admin page' do
      subscription = create(:subscription, tile: create(:tile), subscriber: create(:user))

      get :index

      expect(response.body).to have_link(subscription.subscriber.email, href: admin_user_path(subscription.subscriber))
    end

    it 'does not show a subscription with no subscriber as an unsubscribed tile' do
      subscription = create(:subscription, tile: create(:tile))

      get :index

      expect(response.body).to have_link('Subscription with no subscriber', href: admin_subscription_path(subscription))
    end
  end

  describe 'GET index of tiles with no plot' do
    let!(:loose) { create(:tile, plot: nil) }
    let!(:placed) { create(:tile, plot: create(:plot)) }

    it 'offers them in the plot filter and lists only them' do
      get :index, params: { plot: 'BLANK' }

      expect(response.body).to have_select('plot', selected: '[ No plot ]')
      expect(response.body).to have_link(loose.hashid, href: admin_tile_path(loose))
      expect(response.body).to have_no_link(placed.hashid, href: admin_tile_path(placed))
    end
  end

  describe 'GET index with none' do
    it_behaves_like 'an admin index with a single empty state', 'No tiles found'

    it 'does not render an empty table' do
      get(:index)

      expect(response.body).not_to include('<table')
    end
  end

  describe 'GET index as CSV' do
    def queries_for_export
      get :index, format: :csv # the first request also loads the signed-in admin
      count = 0
      counter = ->(*, payload) { count += 1 unless payload[:cached] || payload[:name] == 'SCHEMA' }
      ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') { get :index, format: :csv }
      count
    end

    def subscribed_tile
      create(:tile).tap { |tile| create(:subscription, tile:, subscriber: create(:user)) }
    end

    it 'does not look up each tile\'s subscriber separately' do
      subscribed_tile
      queries_for_one = queries_for_export
      second = subscribed_tile

      expect(queries_for_export).to eq queries_for_one
      expect(response.body).to include(second.latest_subscription.subscriber.email)
    end
  end

  describe 'GET index map' do
    it 'is drawn when there are tiles' do
      create(:tile)

      get :index

      expect(response.body).to include('data-tiles')
    end

    it 'is left out when no tiles match' do
      get :index

      expect(response.body).not_to include('data-tiles')
    end
  end
end
