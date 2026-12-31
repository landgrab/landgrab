# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'posts/_share_links' do # rubocop:disable RSpec/DescribeClass
  it 'shares the preview text without HTML entities' do
    post = create(:post, preview: %(Bees & "wildflowers" aren't far))

    render 'posts/share_links', post:, shared_access_key: 'abc123'

    href = Nokogiri::HTML5.fragment(rendered).at_css('a[href^="https://wa.me"], a[href*="whatsapp"]')['href']
    expect(Rack::Utils.parse_query(URI(href).query)['text']).to start_with(%(Bees & "wildflowers" aren't far - ))
  end

  def shared_text(post)
    render 'posts/share_links', post:, shared_access_key: 'abc123'

    href = Nokogiri::HTML5.fragment(rendered).at_css('a[href*="whatsapp"]')['href']
    Rack::Utils.parse_query(URI(href).query)['text']
  end

  it 'shares the words of a Markdown preview without its syntax or images' do
    # Assigned after saving, so validation doesn't go looking for the image
    post = create(:post)
    post.preview = "![Hedge](https://example.com/hedge.png)\n\n**Big news:** we planted a _hedge_."

    expect(shared_text(post)).to start_with('Big news: we planted a hedge. - ')
  end

  it 'shares the title when the preview is only an image' do
    post = create(:post, title: 'Spring Planting')
    post.preview = '![Hedge](https://example.com/hedge.png)'

    expect(shared_text(post)).to start_with('Spring Planting - ')
  end
end
