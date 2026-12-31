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

  describe 'links to uploaded files' do
    let(:markdown) do
      '[![A tree](/rails/active_storage/representations/redirect/abc--123/size/tree.jpg)]' \
        '(/rails/active_storage/blobs/redirect/abc--123/tree.jpg) ' \
        '<img src="/rails/active_storage/blobs/redirect/def--456/map.jpg"> ' \
        '![Elsewhere](https://example.org/rails/active_storage/blobs/redirect/ghi--789/pond.jpg)'
    end

    let(:proxy_paths) do
      [
        '/rails/active_storage/blobs/proxy/abc--123/tree.jpg',
        '/rails/active_storage/representations/proxy/abc--123/size/tree.jpg',
        '/rails/active_storage/blobs/proxy/def--456/map.jpg',
        'https://example.org/rails/active_storage/blobs/redirect/ghi--789/pond.jpg'
      ]
    end

    def paths(html = MarkdownRenderer.render(markdown))
      Nokogiri::HTML5.fragment(html).css('[href], [src]').map { |node| node['href'] || node['src'] }
    end

    context 'when files are served through the app' do
      before { allow(ActiveStorage).to receive(:resolve_model_to_route).and_return(:rails_storage_proxy) }

      it 'switches its own links to the proxy form, leaving those of other sites' do
        expect(paths).to eq proxy_paths
      end

      it 'switches images in text rendered without links' do
        expect(paths(MarkdownUnlinkedRenderer.render_unlinked(markdown))).to include('/rails/active_storage/representations/proxy/abc--123/size/tree.jpg')
      end
    end

    context 'when files are not served through the app' do
      it 'leaves the links in the redirect form' do
        expect(paths).to all(include('/redirect/'))
      end
    end
  end
end
