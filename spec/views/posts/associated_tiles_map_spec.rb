# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'posts/_associated_tiles_map' do # rubocop:disable RSpec/DescribeClass
  let(:plot) { create(:plot) }
  let(:post) { create(:post) }
  let(:fit_to_plot) { 'var polygon = L.polygon(latlngs)' }

  before do
    allow(view).to receive(:current_user).and_return(nil)
    create(:post_association, post:, postable: plot)
    create(:post_association, post:, postable: create(:tile, plot:))
  end

  it 'zooms to the plot when every tile shown is in it' do
    render 'posts/associated_tiles_map', post: post.reload

    expect(rendered).to include(fit_to_plot)
  end

  it 'zooms to the tiles when one is outside the plot' do
    create(:post_association, post:, postable: create(:tile, plot: create(:plot, project: plot.project, polygon: 'POLYGON ((-0.01 51.52, -0.0098 51.5201, -0.0096 51.52, -0.01 51.52))')))

    render 'posts/associated_tiles_map', post: post.reload

    expect(rendered).not_to include(fit_to_plot)
    expect(rendered).to include('map.fitBounds(tiles.getBounds())')
  end
end
