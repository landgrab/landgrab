# frozen_string_literal: true

class MarkdownCustomRenderer < Redcarpet::Render::HTML
  def block_quote(quote)
    %(<blockquote class="blockquote">#{quote}</blockquote>)
  end

  def table(header, body)
    "<table class=\"table\">#{header}#{body}</table>"
  end

  def image(link, title, alt_text)
    %(<img src="#{escape(link)}" title="#{escape(title)}" alt="#{escape(alt_text)}" class="rounded img-fluid" />)
  end

  def autolink(link, link_type)
    case link_type
    when :url then url_link(link)
    when :email then email_link(link)
    else raise "Unexpected link_type: #{link_type}"
    end
  end

  def url_link(link)
    slug = YoutubeVideo.id_from(link)
    return youtube_embed(slug) if slug.present?

    normal_link(link)
  end

  # A thumbnail standing in for the player, so that nothing of the player loads until it is asked for.
  # It links to YouTube (for emails, and without JavaScript); layouts/_youtube_facade_script plays it in place.
  def youtube_embed(slug)
    video = YoutubeVideo.new(slug)

    <<~HTML.squish
      <div class="ratio ratio-16x9">
        <a href="#{video.watch_url}" class="youtube-facade" data-youtube-id="#{video.id}">
          <img src="#{video.thumbnail_url}" alt="" class="w-100 h-100 rounded object-fit-cover" />
          <span class="position-absolute top-50 start-50 translate-middle btn btn-dark btn-lg text-nowrap">&#9654; Play video</span>
        </a>
      </div>
    HTML
  end

  def normal_link(link)
    "<a href=\"#{escape(link)}\">#{escape(link)}</a>"
  end

  def email_link(email)
    "<a href=\"mailto:#{escape(email)}\">#{escape(email)}</a>"
  end

  private

  # Redcarpet hands these callbacks the raw text, so a quote or angle bracket would otherwise break the markup
  def escape(text)
    ERB::Util.html_escape(text)
  end
end
