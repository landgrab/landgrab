# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DirectFileUrlService do
  include Rails.application.routes.url_helpers

  let(:blob) do
    ActiveStorage::Blob.create_and_upload!(
      io: file_fixture('images/pixel.png').open, filename: 'pixel.png', content_type: 'image/png'
    )
  end
  let(:variant) { blob.variant(resize_to_limit: [10, 10]) }
  let(:public_storage) { true }

  before do
    ActiveStorage::Current.url_options = { host: 'files.example.com' }
    allow(ActiveStorage::Blob.service).to receive(:public?).and_return(public_storage)
  end

  def direct_url
    %r{\Ahttp://files\.example\.com/}
  end

  it 'links pages straight to a file' do
    expect(polymorphic_url(blob)).to match(direct_url)
  end

  it 'links to the app for a variant which has not been generated' do
    expect(polymorphic_url(variant)).to include('/rails/active_storage/representations/redirect/')
  end

  it 'links straight to a generated variant' do
    expect(polymorphic_url(variant.processed)).to match(direct_url)
  end

  context 'with storage whose URLs expire' do
    let(:public_storage) { false }

    it 'links to the app' do
      expect(polymorphic_url(blob)).to include('/rails/active_storage/blobs/redirect/')
    end
  end

  it 'keeps the host of a direct URL in an image tag' do
    view = ApplicationController.new.tap { |controller| controller.request = ActionDispatch::TestRequest.create }.view_context

    expect(Nokogiri::HTML5.fragment(view.image_tag(blob)).at_css('img')['src']).to match(direct_url)
  end

  describe '.link_directly' do
    def linked(path)
      Nokogiri::HTML5.fragment(described_class.link_directly(%(<img src="#{path}">))).at_css('img')['src']
    end

    it 'swaps the app URL of a file for its direct URL' do
      expect(linked(rails_storage_redirect_path(blob))).to match(direct_url)
    end

    it 'swaps the app URL of a generated variant' do
      variant.processed

      expect(linked(rails_storage_redirect_path(variant))).to match(direct_url)
    end

    it 'keeps the app URL of a variant which has not been generated' do
      path = rails_storage_redirect_path(variant)

      expect(linked(path)).to eq path
    end

    it 'keeps a URL it does not recognise' do
      path = '/rails/active_storage/blobs/redirect/abc--123/tree.jpg'

      expect(linked(path)).to eq path
    end

    it 'leaves the URLs of other sites alone' do
      url = "https://example.org#{rails_storage_redirect_path(blob)}"

      expect(linked(url)).to eq url
    end
  end

  describe 'in Markdown' do
    let(:markdown) { "![Tree](#{rails_storage_redirect_path(blob)})" }

    it 'links emails straight to the file' do
      image = Nokogiri::HTML5.fragment(EmailMarkdownService.render(markdown)).at_css('img')

      expect(image['src']).to match(direct_url)
    end

    it 'links pages straight to the file' do
      html = ApplicationController.helpers.markdown(markdown)

      expect(Nokogiri::HTML5.fragment(html).at_css('img')['src']).to match(direct_url)
    end
  end
end
