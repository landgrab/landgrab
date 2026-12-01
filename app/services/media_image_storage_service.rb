# frozen_string_literal: true

# Stores an image as an unattached upload for a media library; it is attached to its record
# when the record is saved with the image's signed id.
class MediaImageStorageService
  class << self
    # custom_metadata is stored alongside the alt text, for example { youtube_id: '...' }
    def store(io:, filename:, content_type:, alt:, custom_metadata: {})
      blob = ActiveStorage::Blob.create_and_upload!(
        io:,
        filename:,
        content_type:,
        metadata: { custom: custom_metadata.merge(alt:) }
      )
      blob.analyze
      blob
    end
  end
end
