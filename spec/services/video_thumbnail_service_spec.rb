# frozen_string_literal: true

require 'rails_helper'

RSpec.describe VideoThumbnailService do
  describe '.store' do
    let(:url) { 'https://www.youtube.com/watch?v=abc-123_XY' }
    let(:max_url) { 'https://img.youtube.com/vi/abc-123_XY/maxresdefault.jpg' }
    let(:high_url) { 'https://img.youtube.com/vi/abc-123_XY/hqdefault.jpg' }
    let(:image) { { body: file_fixture('images/pixel.png').binread, headers: { 'Content-Type' => 'image/png' } } }

    before do
      stub_request(:get, max_url).to_return(**image)
      stub_request(:get, high_url).to_return(**image)
    end

    it 'stores the thumbnail named after the video, with its ID and a default alt text' do
      blob = described_class.store(url)

      expect(blob).to be_persisted
      expect(blob.filename.to_s).to eq 'youtube-abc-123_XY.jpg'
      expect(blob.custom_metadata).to include('youtube_id' => 'abc-123_XY', 'alt' => 'Video thumbnail')
    end

    it 'uses the alt text given' do
      expect(described_class.store(url, alt: '  A   walk ').custom_metadata['alt']).to eq 'A walk'
    end

    it 'falls back to the smaller thumbnail when the largest does not exist' do
      stub_request(:get, max_url).to_return(status: 404)

      expect { described_class.store(url) }.to change(ActiveStorage::Blob, :count).by(1)
      expect(a_request(:get, high_url)).to have_been_made
    end

    it 'fails when no thumbnail can be downloaded, storing nothing' do
      stub_request(:get, max_url).to_return(status: 404)
      stub_request(:get, high_url).to_return(status: 404)

      expect { described_class.store(url) }.to raise_error(described_class::Error, /could not be downloaded/)
      expect(ActiveStorage::Blob.count).to eq 0
    end

    it 'fails when the URL is not a video link, downloading nothing' do
      expect { described_class.store('https://example.com/watch?v=abc-123_XY') }
        .to raise_error(described_class::Error, 'must be a YouTube video link')
      expect(a_request(:get, /img\.youtube\.com/)).not_to have_been_made
    end

    it 'fails when what is downloaded is not an image, storing nothing' do
      stub_request(:get, max_url).to_return(body: 'just text', headers: { 'Content-Type' => 'text/plain' })

      expect { described_class.store(url) }.to raise_error(described_class::Error, /must be a PNG, JPEG, WebP or GIF image/)
      expect(ActiveStorage::Blob.count).to eq 0
    end
  end
end
