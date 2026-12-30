# frozen_string_literal: true

class MarkdownCustomUnlinkedRenderer < MarkdownCustomRenderer
  def link(_link, _title, content)
    content
  end

  # Override to still embed YouTube vids, but not linkify normal URLs
  def url_link(link)
    slug = YoutubeVideo.id_from(link)
    return youtube_embed(slug) if slug.present?

    ERB::Util.html_escape(link)
  end
end
