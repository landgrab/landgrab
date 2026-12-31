# frozen_string_literal: true

class MarkdownCustomRenderer < Redcarpet::Render::HTML
  # A link or image source pointing at an uploaded file's redirect URL, up to the "redirect"
  REDIRECTED_FILE_ATTRIBUTE = %r{((?:src|href)=["']/rails/active_storage/(?:blobs|representations))/redirect/}

  # Saved text always holds the redirect form, so it is switched here when files are served through the app
  def postprocess(html)
    return html unless ActiveStorage.resolve_model_to_route == :rails_storage_proxy

    html.gsub(REDIRECTED_FILE_ATTRIBUTE, '\\1/proxy/')
  end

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

  def youtube_embed(slug)
    <<~HTML.squish
      <div class="ratio ratio-16x9">
        <iframe width="560" height="315"
                src="https://www.youtube.com/embed/#{slug}"
                title="Video"
                frameborder="0"
                allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
                allowfullscreen></iframe>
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
