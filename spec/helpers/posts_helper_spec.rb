# frozen_string_literal: true

require "#{File.dirname(__FILE__)}/../../app/helpers/posts_helper"

RSpec.describe PostsHelper do
  describe '#markdown' do
    it 'renders images with rounded corners' do
      markdown = '![my_alt_text](/my_img.png "my_title")'
      html = helper.markdown(markdown)

      expect(html).to eq %(<p><img src="/my_img.png" title="my_title" alt="my_alt_text" class="rounded img-fluid" /></p>\n)
    end

    %w[
      https://www.youtube.com/watch?v=abc-123
      https://youtube.com/shorts/abc-123
      https://youtu.be/abc-123
    ].each do |yt_link|
      it "renders a link to the video, and no player, for YouTube URL #{yt_link}" do
        html = Nokogiri::HTML5.fragment(helper.markdown(yt_link))
        facade = html.at_css('div.ratio.ratio-16x9 > a.youtube-facade[data-youtube-id="abc-123"]')

        expect(facade['href']).to eq 'https://www.youtube.com/watch?v=abc-123'
        expect(html.css('iframe')).to be_empty
      end

      it "shows a thumbnail and a play button for YouTube URL #{yt_link}" do
        facade = Nokogiri::HTML5.fragment(helper.markdown(yt_link)).at_css('a.youtube-facade')

        expect(facade.at_css('img')['src']).to eq 'https://img.youtube.com/vi/abc-123/hqdefault.jpg'
        expect(facade.text.strip).to end_with 'Play video'
      end
    end
  end

  describe '#markdown_excerpt' do
    it 'returns nil for blank text' do
      expect(helper.markdown_excerpt('', length: 100)).to be_nil
    end

    it 'renders normal markdown, without links' do
      html = helper.markdown_excerpt("Hello **bold** and [a link](https://example.com)\n\n- one\n- two", length: 1000)

      expect(html).to include('<strong>bold</strong>')
      expect(html).to include('<li>one</li>')
      expect(html).not_to include('<a ')
    end

    it 'shows only the thumbnail of a YouTube video, with nothing to click' do
      html = Nokogiri::HTML5.fragment(helper.markdown_excerpt('https://youtu.be/abc-123', length: 1000))

      expect(html.at_css('div.ratio img')['src']).to eq 'https://img.youtube.com/vi/abc-123/hqdefault.jpg'
      expect(html.css('a, iframe')).to be_empty
    end

    it 'keeps an embed written as HTML' do
      html = helper.markdown_excerpt('<iframe src="https://player.example.com/1"></iframe>', length: 1000)

      expect(html).to include('src="https://player.example.com/1"')
    end

    it 'strips script tags, event handlers and javascript: URLs' do
      markup = %(<script>alert(1)</script><img src="x" onerror="alert(2)"><a href="javascript:alert(3)">x</a>)
      html = helper.markdown_excerpt(markup, length: 1000)

      expect(html).not_to include('<script', 'onerror', 'javascript:')
    end

    it 'truncates long text without leaving broken markup' do
      html = helper.markdown_excerpt("#{'word ' * 10}<b>#{'bold ' * 300}</b> <div class=\"unterminated", length: 100)

      expect(Nokogiri::HTML5.fragment(html).text.strip.length).to be <= 100
      expect(html.scan('<b>').size).to eq(html.scan('</b>').size)
      expect(html).not_to include('unterminated')
    end

    it 'does not double-escape or mark the input safe' do
      html = helper.markdown_excerpt("Fish & chips < 5\n", length: 1000)

      expect(html).to include('Fish &amp; chips &lt; 5')
    end
  end

  describe '#markdown_unlinked' do
    it 'holds each image in a 16:9 box, so that it has room before it loads' do
      html = Nokogiri::HTML5.fragment(helper.markdown_unlinked('![my_alt_text](/my_img.png "my_title")'))

      expect(html.at_css('p > span.ratio.ratio-16x9.d-block > img.object-fit-scale')['src']).to eq '/my_img.png'
    end

    it 'escapes the alt text' do
      html = Nokogiri::HTML5.fragment(helper.markdown_unlinked('![a "quoted" <name>](/my_img.png)'))

      expect(html.at_css('img')['alt']).to eq 'a "quoted" <name>'
    end
  end

  describe '#markdown_plain_text' do
    it 'has no words for a YouTube video' do
      expect(helper.markdown_plain_text("https://youtu.be/abc-123\n\nHello")).to eq 'Hello'
    end
  end

  describe '#hero_image_share_url' do
    it 'links to the JPEG variant of a stored image, as not every link preview supports WebP' do
      allow(LandgrabService).to receive(:attachments_enabled?).and_return(true)
      project = create(:project, hero_image: Rack::Test::UploadedFile.new(file_fixture('images/pixel.png'), 'image/png'))

      expect(helper.hero_image_share_url(project)).to eq helper.polymorphic_url(project.hero_image.variant(:share))
    end
  end

  describe '#post_og_image_url' do
    let(:post_record) { create(:post) }
    let(:site_default) { 'https://example.com/site.png' }

    def project_with_hero(title: 'Test Project')
      create(:project, title:).tap do |project|
        project.hero_image.attach(io: file_fixture('images/pixel.png').open, filename: 'project_hero.png', content_type: 'image/png')
      end
    end

    before { stub_const('ENV', ENV.to_h.merge('SITE_HERO_IMAGE_URL' => site_default)) }

    # Post only defines `hero_image` when a storage provider is configured at boot, so
    # these examples stub attachments on for the project hero (viewable: false never touches the post's).
    it 'uses the hero image of the only associated project' do
      allow(LandgrabService).to receive(:attachments_enabled?).and_return(true)
      create(:post_association, post: post_record, postable: project_with_hero)

      expect(helper.post_og_image_url(post_record, viewable: false)).to include 'project_hero.png'
    end

    it 'uses the site default when the post has several projects' do
      # Legacy data: validation now prevents this
      allow(LandgrabService).to receive(:attachments_enabled?).and_return(true)
      2.times { |i| build(:post_association, post: post_record, postable: project_with_hero(title: "P#{i}")).save!(validate: false) }

      expect(helper.post_og_image_url(post_record, viewable: false)).to eq site_default
    end

    it 'uses the site default when the project has no hero image' do
      create(:post_association, post: post_record, postable: create(:project, hero_image_url: nil))

      expect(helper.post_og_image_url(post_record, viewable: true)).to eq site_default
    end

    it 'uses the site default when the post has no project' do
      expect(helper.post_og_image_url(post_record, viewable: true)).to eq site_default
    end

    context 'when the post has a hero image', if: LandgrabService.attachments_enabled? do
      before do
        post_record.hero_image.attach(io: file_fixture('images/pixel.png').open, filename: 'pixel.png', content_type: 'image/png')
        create(:post_association, post: post_record, postable: project_with_hero)
      end

      it 'uses it for viewers' do
        expect(helper.post_og_image_url(post_record, viewable: true)).to include 'pixel.png'
      end

      it 'does not expose it to non-viewers' do
        expect(helper.post_og_image_url(post_record, viewable: false)).to include 'project_hero.png'
      end
    end
  end

  describe '#linkify_tiles' do
    let(:tile) { create(:tile, w3w: 'filled.count.soap') }
    let(:link) { "[///filled.count.soap](#{Rails.application.routes.url_helpers.tile_url(tile)})" }

    before { tile }

    it 'links each mention of a known tile' do
      expect(helper.linkify_tiles('At ///filled.count.soap and ///filled.count.soap.')).to eq("At #{link} and #{link}.")
    end

    it 'links a mention written with capitals, keeping its text' do
      expect(helper.linkify_tiles('///Filled.Count.Soap')).to eq(link.sub('filled.count.soap', 'Filled.Count.Soap'))
    end

    it 'leaves unknown addresses alone, including longer ones starting with a known address' do
      create(:tile, w3w: 'filled.count.soaps')

      expect(helper.linkify_tiles('///filled.count.soapy ///not.a.tile')).to eq('///filled.count.soapy ///not.a.tile')
    end

    it 'does not change the string it is given' do
      body = +'At ///filled.count.soap'

      helper.linkify_tiles(body)

      expect(body).to eq('At ///filled.count.soap')
    end
  end
end
