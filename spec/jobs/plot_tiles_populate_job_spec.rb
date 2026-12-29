# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PlotTilesPopulateJob do
  let(:plot) { create(:plot, polygon: 'POLYGON ((-0.02018 51.51576, -0.02002 51.51591, -0.01981 51.51558, -0.02018 51.51576))') }
  # One large tile covering the whole of the plot's bounding box
  let!(:tile) { create(:tile, southwest: 'POINT(-0.0203 51.5155)', northeast: 'POINT(-0.0197 51.516)') }

  before { allow(W3wApiService).to receive(:convert_to_w3w) }

  it 'gives the plot back a tile inside it which has no plot, without looking it up again' do
    described_class.perform_now(plot.id)

    expect(tile.reload.plot).to eq plot
    expect(W3wApiService).not_to have_received(:convert_to_w3w)
  end

  it 'marks the plot as populated' do
    described_class.perform_now(plot.id)

    expect(plot.reload).to be_tile_population_status_succeeded
  end

  it 'reports a missing plot as missing, rather than failing while recording the error' do
    expect { described_class.perform_now(0) }.to raise_error(ActiveRecord::RecordNotFound)
  end
end
