# frozen_string_literal: true

RSpec.describe 'tiles/_search' do # rubocop:disable RSpec/DescribeClass
  it 'closes the results container after the results' do
    tiles = [create(:tile, w3w: 'filled.count.soap')]

    render partial: 'tiles/search', locals: { tiles: }

    results = Nokogiri::HTML5.fragment(rendered).at_css('#search_results_container')
    expect(results.css('.search_result').size).to eq 1
    expect(results.css('script')).to be_empty
  end
end
