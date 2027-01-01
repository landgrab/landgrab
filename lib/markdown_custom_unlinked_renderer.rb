# frozen_string_literal: true

class MarkdownCustomUnlinkedRenderer < MarkdownCustomRenderer
  def link(_link, _title, content)
    content
  end

  # Override to still show YouTube vids, but not linkify normal URLs
  def url_link(link)
    slug = YoutubeVideo.id_from(link)
    return youtube_embed(slug) if slug.present?

    ERB::Util.html_escape(link)
  end

  # Unlinked output sits inside links such as preview cards, where a video can't be played,
  # so only its thumbnail is shown
  def youtube_embed(slug)
    video = YoutubeVideo.new(slug)

    <<~HTML.squish
      <div class="ratio ratio-16x9">
        <img src="#{video.thumbnail_url}" alt="Video thumbnail" class="w-100 h-100 rounded object-fit-cover" loading="lazy" />
      </div>
    HTML
  end
end
