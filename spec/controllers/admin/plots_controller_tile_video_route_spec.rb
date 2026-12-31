# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  let(:admin) { create(:user, admin: true) }
  let(:plot) { create(:plot, title: 'Test Plot') }

  describe 'GET tile_video_route' do
    context 'when signed in as an admin' do
      before do
        sign_in(admin, scope: :user)
        create(:tile, plot:, w3w: 'avail.able.tile')
        create(:subscription, tile: subscribed_tile, subscriber: create(:user), stripe_status: 'active')
        create(:subscription, tile: cancelled_tile, subscriber: create(:user), stripe_status: 'canceled')
        other_plot_tile.update!(latest_subscription: create(:subscription, tile: other_plot_tile, subscriber: create(:user)))
      end

      let!(:subscribed_tile) { create(:tile, plot:, w3w: 'sub.scribed.tile') }
      let!(:cancelled_tile) { create(:tile, plot:, w3w: 'can.celled.tile') }
      let!(:other_plot_tile) { create(:tile, plot: create(:plot, :elsewhere), w3w: 'other.plot.tile') }

      def manifest_tiles
        Zip::InputStream.open(StringIO.new(response.body)) do |zip|
          while (entry = zip.get_next_entry)
            return CSV.parse(zip.read, headers: true).pluck('what3words') if entry.name == 'manifest.csv'
          end
        end
      end

      it 'downloads a ZIP named after the plot' do
        get :tile_video_route, params: { id: plot.hashid }

        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq 'application/zip'
        expect(response.headers['Content-Disposition']).to include('attachment').and include('test-plot-tile-video-route.zip')
      end

      it 'defaults to the plot\'s tiles with a usable subscription' do
        get :tile_video_route, params: { id: plot.hashid }

        expect(manifest_tiles).to eq ['sub.scribed.tile']
      end

      it 'includes every tile of the plot, and no others, when asked for all tiles' do
        get :tile_video_route, params: { id: plot.hashid, tiles: 'all' }

        expect(manifest_tiles).to contain_exactly('sub.scribed.tile', 'can.celled.tile', 'avail.able.tile')
      end

      it 'redirects with an alert when the plot has no matching tiles' do
        Tile.where(plot:).find_each { |tile| tile.update!(plot: nil) }

        get :tile_video_route, params: { id: plot.hashid, tiles: 'all' }

        expect(response).to redirect_to(admin_plot_path(plot))
        expect(flash[:alert]).to eq 'There are no tiles in this plot to film.'
      end
    end

    context 'when signed in as a non-admin' do
      before { sign_in(create(:user, admin: false), scope: :user) }

      it 'is not found' do
        get :tile_video_route, params: { id: plot.hashid }

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
