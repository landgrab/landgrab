# frozen_string_literal: true

# The storage provider's own URL for an uploaded file, so that pages can link straight to it rather than to
# an app URL which redirects there. There isn't one until a variant has been generated, which happens the
# first time its app URL is requested, nor for storage whose URLs expire.
class DirectFileUrlService
  # The app URL of an uploaded file, as saved in Markdown text
  SAVED_PATH = %r{\A/rails/active_storage/(?<kind>blobs|representations)/redirect/(?<signed_id>[^/]+)/(?<rest>.+)\z}
  # A link or image source in rendered HTML which points at an uploaded file
  FILE_ATTRIBUTE = %r{(?<opening>\s(?:src|href)=["'])(?<path>/rails/active_storage/[^"']+)}

  class << self
    # For a blob or variant; nil when the app URL has to be used
    def url_for(file)
      blob = file.respond_to?(:variation) ? file.blob : file

      file.url.presence if permanent_urls?(blob.service)
    end

    # For the app URL of a file; nil when it has to be kept
    def url_for_path(path)
      match = SAVED_PATH.match(path.to_s)
      blob = match && ActiveStorage::Blob.find_signed(match[:signed_id])
      return unless blob

      url_for(match[:kind] == 'blobs' ? blob : blob.representation(match[:rest].split('/').first))
    rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveStorage::UnrepresentableError
      nil
    end

    # Rendered HTML with its app URLs for files replaced by direct ones, where there are any
    def link_directly(html)
      html.gsub(FILE_ATTRIBUTE) do
        match = Regexp.last_match
        url = url_for_path(match[:path])

        "#{match[:opening]}#{url ? ERB::Util.html_escape(url) : match[:path]}"
      end
    end

    private

    # Cloudinary's URLs don't expire, though its service isn't marked as public
    def permanent_urls?(service)
      service.public? || service.class.name.end_with?('CloudinaryService')
    end
  end
end
