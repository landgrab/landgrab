# frozen_string_literal: true

# Stores the thumbnail of a video as an image for a media library. Only YouTube videos are
# supported for now.
class VideoThumbnailService
  class Error < StandardError; end

  DEFAULT_ALT = 'Video thumbnail'

  class << self
    # The stored thumbnail's blob, tagged with the video's ID in its custom metadata as youtube_id.
    # Raises Error if the URL isn't a video link or no thumbnail could be stored.
    def store(url, alt: nil)
      video = YoutubeVideo.from_url(url) || raise(Error, 'must be a YouTube video link')
      download = download_thumbnail(video)
      raise Error, 'must be a PNG, JPEG, WebP or GIF image' unless ImageAttachmentValidator::CONTENT_TYPES.include?(download.content_type)

      MediaImageStorageService.store(
        io: download.io,
        filename: "youtube-#{video.id}.jpg",
        content_type: download.content_type,
        alt: alt.to_s.squish.presence || DEFAULT_ALT,
        custom_metadata: { youtube_id: video.id }
      )
    end

    private

    # The first thumbnail that can be downloaded, as not every video has every size
    def download_thumbnail(video)
      error = nil

      video.thumbnail_urls.each do |thumbnail_url|
        return ImageDownloadService.download(thumbnail_url, max_bytes: ImageAttachmentValidator::MAX_SIZE)
      rescue ImageDownloadService::Error => e
        error = e
      end

      raise Error, error.message
    end
  end
end
