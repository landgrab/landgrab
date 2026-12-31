# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'posts/_share_links' do # rubocop:disable RSpec/DescribeClass
  it 'shares the preview text without HTML entities' do
    post = create(:post, preview: %(Bees & "wildflowers" aren't far))

    render 'posts/share_links', post:, shared_access_key: 'abc123'

    href = Nokogiri::HTML5.fragment(rendered).at_css('a[href^="https://wa.me"], a[href*="whatsapp"]')['href']
    expect(Rack::Utils.parse_query(URI(href).query)['text']).to start_with(%(Bees & "wildflowers" aren't far - ))
  end
end
