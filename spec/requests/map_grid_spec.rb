# frozen_string_literal: true

RSpec.describe 'The What3Words grid on maps' do
  let(:plot) { create(:plot) }

  it 'is requested from the API, without loading the What3Words SDK' do
    get plot_path(plot)

    expect(response.body).to include('https://api.what3words.com/v3/grid-section')
    expect(response.parsed_body.css('script[src*="what3words"]')).to be_empty
  end
end
