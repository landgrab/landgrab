# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  render_views

  before do
    sign_in(create(:user, admin: true), scope: :user)
    Tile.delete_all
    Plot.delete_all
  end

  describe 'GET index with none' do
    it_behaves_like 'an admin index with a single empty state', 'No plots found'
  end

  describe 'GET index ordering' do
    it 'lists the newest plots first' do
      create(:plot, title: 'Older Plot')
      create(:plot, :elsewhere, title: 'Newer Plot')

      get :index

      expect(response.body.index('Newer Plot')).to be < response.body.index('Older Plot')
    end
  end

  describe 'GET index with tiles' do
    let(:plot) { create(:plot, title: 'Counted Plot') }

    before { create_list(:tile, 3, plot:) }

    it 'shows the number of tiles in each plot' do
      get :index

      expect(response.body).to have_link('3', href: admin_tiles_path(plot:))
    end

    it 'does not HTML-escape the csv' do
      plot.update!(title: %(Freya's "Meadow" & <Wood>))

      get :index, format: :csv

      expect(CSV.parse(response.body, headers: true).first['Title']).to eq(%(Freya's "Meadow" & <Wood>))
    end

    it 'includes the number of tiles in the csv' do
      get :index, format: :csv

      expect(response.body.lines.second).to include(',3,')
    end
  end

  describe 'GET index as CSV with an uploaded image' do
    before { allow(LandgrabService).to receive(:attachments_enabled?).and_return(true) }

    it 'links to the stored image' do
      create(:plot, hero_image: Rack::Test::UploadedFile.new(file_fixture('images/pixel.png'), 'image/png'))

      get :index, format: :csv

      expect(CSV.parse(response.body, headers: true).first['Hero Image URL']).to end_with('/pixel.png')
    end
  end
end
