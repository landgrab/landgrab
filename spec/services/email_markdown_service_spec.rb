# frozen_string_literal: true

RSpec.describe EmailMarkdownService do
  describe '.render' do
    it 'renders the supported basics' do
      html = described_class.render("Hello **bold** and *italic*\n\n- one\n- two\n\n1. first\n\n[a link](https://example.org)")

      expect(html).to include('<strong>bold</strong>', '<em>italic</em>', '<li>one</li>', '<ol>', '<a href="https://example.org">a link</a>')
    end

    it 'keeps images, without the web styling classes' do
      html = described_class.render('![A tree](https://example.org/tree.jpg)')

      expect(html).to include('src="https://example.org/tree.jpg"', 'alt="A tree"')
      expect(html).not_to include('img-fluid')
    end

    it 'makes relative links and images absolute' do
      html = described_class.render("[map](/projects)\n\n![tree](/tree.jpg)")

      expect(html).to include('href="http://example.com/projects"', 'src="http://example.com/tree.jpg"')
    end

    it 'leaves images unlinked by default' do
      expect(described_class.render('![A tree](https://example.org/tree.jpg)')).not_to include('<a ')
    end

    it 'turns a YouTube video into a thumbnail linking to it' do
      html = Nokogiri::HTML5.fragment(described_class.render('https://youtu.be/dQw4w9WgXcQ'))
      link = html.at_css('a')

      expect(link['href']).to eq 'https://www.youtube.com/watch?v=dQw4w9WgXcQ'
      expect(link.at_css('img')['src']).to eq 'https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg'
      expect(link.text.strip).to end_with 'Play video'
    end

    it 'removes scripts and other unsafe markup' do
      html = described_class.render("<script>alert(1)</script>\n\n<a href=\"javascript:alert(1)\" onclick=\"x()\">hi</a>")

      expect(html).not_to include('<script', 'javascript:', 'onclick')
    end

    it 'is empty for blank text' do
      expect(described_class.render(nil)).to eq ''
    end
  end

  describe '.render with link_images_to' do
    subject(:links) { Nokogiri::HTML5.fragment(html).css('a').map { |link| [link['href'], link.css('img').size] } }

    let(:html) { described_class.render(markdown, link_images_to: 'https://example.org/post') }

    context 'with an unlinked image' do
      let(:markdown) { 'Look: ![A tree](/tree.jpg) here' }

      it { is_expected.to eq [['https://example.org/post', 1]] }

      it 'keeps the image and the text around it in place' do
        expect(html).to match(%r{Look: <a href="[^"]+"><img [^>]+></a> here})
      end
    end

    context 'with an image linked to itself' do
      let(:markdown) { '[![A tree](/tree.jpg)](/tree.jpg)' }

      it { is_expected.to eq [['https://example.org/post', 1]] }
    end

    context 'with a stored image linked to its full-size file' do
      let(:markdown) do
        '[![A tree](/rails/active_storage/representations/redirect/abc--123/size/tree.jpg)]' \
          '(/rails/active_storage/blobs/redirect/abc--123/tree.jpg)'
      end

      it { is_expected.to eq [['https://example.org/post', 1]] }
    end

    context 'with a stored image linked to a different file' do
      let(:markdown) do
        '[![A tree](/rails/active_storage/representations/redirect/abc--123/size/tree.jpg)]' \
          '(/rails/active_storage/blobs/redirect/def--456/map.jpg)'
      end

      it { is_expected.to eq [['http://example.com/rails/active_storage/blobs/redirect/def--456/map.jpg', 1]] }
    end

    context 'with an image linked elsewhere' do
      let(:markdown) { '[![A tree](/tree.jpg)](https://example.org/elsewhere)' }

      it { is_expected.to eq [['https://example.org/elsewhere', 1]] }
    end

    context 'with a text link' do
      let(:markdown) { '[Map](https://example.org/map)' }

      it { is_expected.to eq [['https://example.org/map', 0]] }
    end
  end

  describe '.unsupported_elements' do
    it 'accepts the supported basics' do
      markdown = "Hello **bold** *italic*\n\n- one\n- two\n\n[link](https://example.org) ![alt](https://example.org/a.jpg)"

      expect(described_class.unsupported_elements(markdown)).to be_empty
    end

    it 'is empty for blank text' do
      expect(described_class.unsupported_elements(nil)).to be_empty
    end

    {
      'a table' => "| a | b |\n|---|---|\n| 1 | 2 |",
      'code' => "```\nputs 1\n```",
      'a heading' => '## Big news',
      'a quote' => '> wise words',
      'an embedded video or frame' => 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      'an unsupported <video> element' => '<video src="a.mp4"></video>'
    }.each do |description, markdown|
      it "reports #{description}" do
        expect(described_class.unsupported_elements(markdown)).to include(description)
      end
    end

    it 'reports inline code' do
      expect(described_class.unsupported_elements('Run `rake`')).to eq ['code']
    end

    it 'reports each kind once, and does not blame the wrapper around an embed' do
      markdown = "## One\n\n### Two\n\nhttps://youtu.be/dQw4w9WgXcQ"

      expect(described_class.unsupported_elements(markdown)).to contain_exactly('a heading', 'an embedded video or frame')
    end
  end
end
