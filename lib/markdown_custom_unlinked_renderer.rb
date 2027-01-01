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

  # These images are previews of unknown size, so each gets a 16:9 box to stop the page jumping as it
  # loads. It is shown whole, and not enlarged. A span, as Markdown images sit inside paragraphs.
  def image(link, title, alt_text)
    img = %(<img src="#{escape(link)}" title="#{escape(title)}" alt="#{escape(alt_text)}" class="rounded object-fit-scale" />)

    %(<span class="ratio ratio-16x9 d-block">#{img}</span>)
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
