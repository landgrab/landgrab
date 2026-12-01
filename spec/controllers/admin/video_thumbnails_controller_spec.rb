# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Admin::VideoThumbnailsController do
  let(:admin) { create(:user, admin: true) }
  let(:attachments_enabled) { true }
  let(:url) { 'https://youtu.be/abc-123_XY' }
  let(:thumbnail_url) { 'https://img.youtube.com/vi/abc-123_XY/maxresdefault.jpg' }

  before do
    allow(LandgrabService).to receive(:attachments_enabled?).and_return(attachments_enabled)
    stub_request(:get, thumbnail_url).to_return(body: file_fixture('images/pixel.png').binread, headers: { 'Content-Type' => 'image/png' })
  end

  describe 'POST create' do
    context 'when signed in as an admin' do
      before { sign_in(admin, scope: :user) }

      it 'stores the thumbnail as an unattached upload' do
        expect { post :create, params: { url: } }.to change(ActiveStorage::Blob, :count).by(1)
      end

      it 'describes the stored thumbnail for the media library' do
        post :create, params: { url: }

        expect(response).to have_http_status(:created)
        expect(response.parsed_body).to include('filename' => 'youtube-abc-123_XY.jpg', 'alt' => 'Video thumbnail',
                                                'youtube_id' => 'abc-123_XY')
        expect(response.parsed_body.values_at('thumb_url', 'web_url', 'full_url')).to all(be_present)
      end

      it 'uses the alt text given' do
        post :create, params: { url:, alt: 'A walk in the woods' }

        expect(response.parsed_body['alt']).to eq 'A walk in the woods'
      end

      it 'rejects links which are not YouTube videos' do
        expect { post :create, params: { url: 'https://example.com/video' } }.not_to change(ActiveStorage::Blob, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body['error']).to eq 'Video thumbnail must be a YouTube video link'
      end

      it 'rejects videos whose thumbnail cannot be downloaded' do
        stub_request(:get, thumbnail_url).to_return(status: 404)
        stub_request(:get, 'https://img.youtube.com/vi/abc-123_XY/hqdefault.jpg').to_return(status: 404)

        expect { post :create, params: { url: } }.not_to change(ActiveStorage::Blob, :count)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.parsed_body['error']).to include('could not be downloaded')
      end

      it 'requires a URL' do
        post :create

        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'when signed in as a non-admin' do
      before { sign_in(create(:user), scope: :user) }

      it 'does not store anything' do
        expect { post :create, params: { url: } }.not_to change(ActiveStorage::Blob, :count)
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when attachments are not enabled' do
      let(:attachments_enabled) { false }

      before { sign_in(admin, scope: :user) }

      it 'does not store anything' do
        expect { post :create, params: { url: } }.not_to change(ActiveStorage::Blob, :count)
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
