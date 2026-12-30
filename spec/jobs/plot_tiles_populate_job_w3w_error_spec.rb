# frozen_string_literal: true

require 'rails_helper'

RSpec.describe PlotTilesPopulateJob do
  let(:plot) { create(:plot, polygon: 'POLYGON ((-0.02018 51.51576, -0.02002 51.51591, -0.01981 51.51558, -0.02018 51.51576))') }

  before do
    allow(W3wApiService).to receive(:convert_to_w3w).and_return('error' => { 'code' => 'QuotaExceeded', 'message' => 'Quota exceeded' })
  end

  it 'reports why What3Words refused, and marks the plot as errored' do
    expect { described_class.perform_now(plot.id) }.to raise_error(W3wApiService::Error, 'Quota exceeded')
    expect(plot.reload).to be_tile_population_status_errored
  end
end
