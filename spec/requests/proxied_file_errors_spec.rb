# frozen_string_literal: true

require 'rails_helper'
require 'active_storage/service/checked_cloudinary_service'

RSpec.describe 'Proxying a file which Cloudinary fails to serve' do
  let(:service) { ActiveStorage::Service::CheckedCloudinaryService.new(cloud_name: 'example') }
  let(:blob) do
    ActiveStorage::Blob.create!(
      key: 'abc123', filename: 'pixel.png', content_type: 'image/png', byte_size: 70, checksum: 'unused',
      service_name: 'test'
    )
  end

  before do
    allow(ActiveStorage::Blob.services).to receive(:fetch).and_return(service)
  end

  def fetch_file(status:, headers: {})
    stub_request(:get, /res\.cloudinary\.com/).to_return(status:, body: 'Cloudinary says no')
    get rails_storage_proxy_path(blob), headers:
  end

  it 'reports a missing file as not found, without letting it be cached' do
    fetch_file(status: 404)

    expect([response.status, response.headers['Cache-Control']]).to eq [404, 'no-cache']
  end

  it 'reports any other failure as an error, without letting it be cached' do
    fetch_file(status: 420)

    expect([response.status, response.headers['Cache-Control']]).to eq [500, 'no-cache']
  end

  it 'streams a file which Cloudinary does serve' do
    stub_request(:get, /res\.cloudinary\.com/).to_return(status: 200, body: 'image bytes')

    get rails_storage_proxy_path(blob)

    expect([response.status, response.body]).to eq [200, 'image bytes']
  end

  it 'reports a failed range request as an error' do
    expect { fetch_file(status: 500, headers: { 'Range' => 'bytes=0-9' }) }.to raise_error(ActiveStorage::Service::CheckedCloudinaryService::DownloadError)
  end

  it 'is the adapter used for Cloudinary in production' do
    config = ActiveSupport::ConfigurationFile.parse(Rails.root.join('config/storage/production.yml'))

    expect(config.dig('cloudinary', 'service')).to eq 'CheckedCloudinary'
  end
end
