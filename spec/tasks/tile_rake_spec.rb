# frozen_string_literal: true

require 'rails_helper'
require 'rake'

RSpec.describe 'tile:populate_from_polygon' do # rubocop:disable RSpec/DescribeClass
  let(:plot) { create(:plot) }

  before do
    Rails.application.load_tasks unless Rake::Task.task_defined?('tile:populate_from_polygon')
    Rake::Task['tile:populate_from_polygon'].reenable
  end

  it 'populates the tiles of the plot with the given hashid' do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('PLOT_ID').and_return(plot.hashid)
    allow(PlotTilesPopulateJob).to receive(:perform_now)

    Rake::Task['tile:populate_from_polygon'].invoke

    expect(PlotTilesPopulateJob).to have_received(:perform_now).with(plot.id)
  end
end
