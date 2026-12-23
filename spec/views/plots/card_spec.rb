# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'plots/_card' do # rubocop:disable RSpec/DescribeClass
  let(:plot) { build_stubbed(:plot, title: 'Card Plot', description: 'A **wildflower** meadow <script>alert(1)</script>') }
  let(:html) { Nokogiri::HTML5.fragment(rendered) }

  before { render partial: 'plots/card', locals: { plot:, tile_count: 0, available_tile_count: 0 } }

  it 'renders the description as markdown without scripts' do
    expect(html.css('.card-body strong').text).to eq('wildflower')
    expect(html.css('script')).to be_empty
  end
end
