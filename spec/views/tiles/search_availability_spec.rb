# frozen_string_literal: true

RSpec.describe 'tiles/_search' do # rubocop:disable RSpec/DescribeClass
  it 'says which results are available without relying on colour' do
    free = create(:tile, w3w: 'filled.count.soap')
    taken = create(:subscription, tile: create(:tile, w3w: 'apple.mango.plum')).tile.reload

    render partial: 'tiles/search', locals: { tiles: [free, taken] }

    expect(rendered).to have_css('a[title="Available"]', exact_text: 'filled.count.soap')
    expect(rendered).to have_css('a[title="Unavailable"]', exact_text: 'apple.mango.plum')
  end
end
