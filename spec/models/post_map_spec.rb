# frozen_string_literal: true

RSpec.describe PostMap do
  subject(:post_map) { described_class.new(post.reload) }

  let(:post) { create(:post) }
  let(:project) { create(:project) }
  let(:meadow) { create(:plot, project:, title: 'Meadow') }
  let(:woodland) { create(:plot, project:, title: 'Woodland', polygon: 'POLYGON ((-0.01 51.52, -0.0098 51.5201, -0.0096 51.52, -0.01 51.52))') }

  def associate(postable)
    create(:post_association, post:, postable:)
    postable
  end

  context 'when every tile is in the associated plot' do
    before do
      associate(meadow)
      associate(create(:tile, plot: meadow))
    end

    it 'zooms to the plot without an overview' do
      expect([post_map.plot, post_map.plot_overview]).to eq([meadow, nil])
    end
  end

  context 'when the only tile is outside the associated plot' do
    before do
      associate(meadow)
      associate(create(:tile, plot: woodland))
    end

    it 'has neither a plot nor an overview, so the map fits the tile' do
      expect([post_map.plot, post_map.plot_overview]).to eq([nil, nil])
    end
  end

  context 'when tiles are in several plots' do
    before do
      associate(meadow)
      associate(create(:tile, plot: meadow))
      mentioned = associate(create(:tile, plot: woodland))
      post.update!(body: "See ///#{mentioned.w3w} and ///#{create(:tile, plot: woodland).w3w}")
    end

    it 'labels each plot with its number of tiles, counting each tile once' do
      labels = JSON.parse(post_map.plot_overview.to_geojson).map { |feature| feature['properties']['label'] }

      expect(labels).to eq(['Meadow: 1 tile', 'Woodland: 2 tiles'])
    end

    it 'does not zoom to the associated plot' do
      expect(post_map.plot).to be_nil
    end
  end

  context 'when a tile has no plot' do
    before do
      associate(create(:tile, plot: meadow))
      associate(create(:tile, plot: woodland))
      associate(create(:tile, plot: nil))
    end

    it 'has no overview, so that tile is not hidden' do
      expect(post_map.plot_overview).to be_nil
    end
  end
end
