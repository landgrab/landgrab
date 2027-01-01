# frozen_string_literal: true

# A YouTube video, identified from the URL forms we treat as a video link: when one stands alone
# in Markdown it is rendered as an embedded player (see MarkdownCustomRenderer).
class YoutubeVideo
  # Matches a bare URL (no surrounding text) for a video; the first capture is the video ID
  URL_PATTERN = %r{^(?:https?:)?(?://)?(?:youtu\.be/|(?:www\.|m\.)?youtube\.com/(?:watch|v|embed|shorts|live)(?:\.php)?(?:\?.*v=|/))([a-zA-Z0-9_-]{7,15})(?:[?&][a-zA-Z0-9_-]+=[a-zA-Z0-9_-]+)*$}
  # Thumbnail sizes in order of preference. Not every video has the largest, but all have the others.
  THUMBNAIL_NAMES = %w[maxresdefault hqdefault].freeze

  attr_reader :id

  class << self
    # The video a URL links to, or nil when it isn't a video link
    def from_url(url)
      id = id_from(url)
      new(id) if id
    end

    def id_from(url)
      url.to_s[URL_PATTERN, 1]
    end
  end

  def initialize(id)
    @id = id
  end

  # The video's page on YouTube
  def watch_url
    "https://www.youtube.com/watch?v=#{id}"
  end

  # The thumbnail every video has, for when it can't be checked which sizes exist
  def thumbnail_url
    thumbnail_urls.last
  end

  # The URLs of the video's thumbnails, best first
  def thumbnail_urls
    THUMBNAIL_NAMES.map { |name| "https://img.youtube.com/vi/#{id}/#{name}.jpg" }
  end
end
