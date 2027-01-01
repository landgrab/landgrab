# frozen_string_literal: true

require 'active_storage/service/cloudinary_service'

module ActiveStorage
  class Service
    # Cloudinary's adapter hands back the body of a failed response as though it were the file. When files are
    # served through the app (ACTIVE_STORAGE_PROXY) that would be cached as the image for a year, so this raises
    # instead, which Active Storage turns into an uncached error response.
    class CheckedCloudinaryService < CloudinaryService
      class DownloadError < ActiveStorage::Error; end

      def download(key, &block)
        return instrument(:download, key:) { fetch(key, &:read_body) } unless block

        instrument(:streaming_download, key:) { fetch(key) { |response| response.read_body(&block) } }
      end

      # The bytes of the file within the range
      def download_chunk(key, range)
        instrument(:download_chunk, key:, range:) do
          last = range.end && (range.exclude_end? ? range.end - 1 : range.end)

          fetch(key, 'Range' => "bytes=#{range.begin}-#{last}", &:read_body)
        end
      end

      private

      def fetch(key, headers = {})
        uri = URI(url(key))

        Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https') do |http|
          http.request(Net::HTTP::Get.new(uri, headers)) do |response|
            raise ActiveStorage::FileNotFoundError if response.is_a?(Net::HTTPNotFound)
            raise DownloadError, "Cloudinary responded #{response.code}" unless response.is_a?(Net::HTTPSuccess)

            break yield(response)
          end
        end
      end
    end
  end
end
