# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  let(:admin) { create(:user, admin: true) }
  let(:plot) { create(:plot, title: 'Test Plot') }

  describe 'GET flight_area' do
    context 'when signed in as an admin' do
      before { sign_in(admin, scope: :user) }

      it 'downloads a KML file named after the plot' do
        get :flight_area, params: { id: plot.hashid }

        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq 'application/vnd.google-earth.kml+xml'
        expect(response.headers['Content-Disposition']).to include('attachment').and include('test-plot-flight-area.kml')
      end

      it 'contains one closed polygon ring' do
        get :flight_area, params: { id: plot.hashid }

        ring = flight_area_ring
        expect(ring.size).to be >= 4
        expect(ring.first).to eq ring.last
      end

      it 'extends about 10 metres beyond every side of the plot' do
        get :flight_area, params: { id: plot.hashid }

        expect(margins_in_metres.values).to all(be_within(0.5).of(10))
      end
    end

    context 'when signed in as a non-admin' do
      before { sign_in(create(:user, admin: false), scope: :user) }

      it 'is not found' do
        get :flight_area, params: { id: plot.hashid }

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  # How far the downloaded area sticks out beyond the plot on each side, in metres
  def margins_in_metres
    plot_lngs, plot_lats = plot.polygon.coordinates.first.transpose
    ring_lngs, ring_lats = flight_area_ring.transpose
    metres_per_degree_lat = 111_320.0
    metres_per_degree_lng = metres_per_degree_lat * Math.cos(plot_lats.max * Math::PI / 180)

    {
      south: (plot_lats.min - ring_lats.min) * metres_per_degree_lat,
      north: (ring_lats.max - plot_lats.max) * metres_per_degree_lat,
      west: (plot_lngs.min - ring_lngs.min) * metres_per_degree_lng,
      east: (ring_lngs.max - plot_lngs.max) * metres_per_degree_lng
    }
  end

  # [[lng, lat], ...] read back from the downloaded KML
  def flight_area_ring
    doc = Nokogiri::XML(response.body)
    doc.remove_namespaces!
    doc.at_xpath('//Polygon/outerBoundaryIs/LinearRing/coordinates').text.split.map do |point|
      point.split(',').first(2).map { |i| Float(i) }
    end
  end
end
