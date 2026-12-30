# frozen_string_literal: true

RSpec.describe MarkdownCustomRenderer do
  def rendered(markdown)
    Nokogiri::HTML5.fragment(MarkdownRenderer.render(markdown))
  end

  it 'keeps quotes and angle brackets in an image description' do
    image = rendered('![The "old" <oak>](https://example.com/oak.png)').at_css('img')

    expect(image['alt']).to eq('The "old" <oak>')
  end

  it 'keeps quotes in a bare web address' do
    link = rendered('https://example.com/?name="oak"').at_css('a')

    expect(link['href']).to start_with('https://example.com/?name="oak')
  end
end
