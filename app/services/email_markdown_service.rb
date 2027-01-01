# frozen_string_literal: true

# Turns markdown into HTML that is safe and simple enough for an email. Only the basics are
# supported: paragraphs, line breaks, bold, italic, links, lists and images. Anything else
# (tables, code, headings, quotes, video embeds, other raw HTML) is reported by
# #unsupported_elements so it can be simplified, never silently dropped.
class EmailMarkdownService
  ALLOWED_TAGS = %w[p br strong em a ul ol li img].freeze
  ALLOWED_ATTRIBUTES = %w[href src alt title].freeze

  DESCRIPTIONS = {
    'table' => 'a table', 'thead' => 'a table', 'tbody' => 'a table', 'tr' => 'a table', 'th' => 'a table', 'td' => 'a table',
    'pre' => 'code', 'code' => 'code',
    'iframe' => 'an embedded video or frame',
    'blockquote' => 'a quote',
    'h1' => 'a heading', 'h2' => 'a heading', 'h3' => 'a heading', 'h4' => 'a heading', 'h5' => 'a heading', 'h6' => 'a heading'
  }.freeze

  # The blob and representation URLs of a stored file; the capture is the file's signed ID
  STORED_FILE_PATH = %r{/rails/active_storage/(?:blobs|representations)/(?:(?:redirect|proxy)/)?([^/]+)/}

  class << self
    # Sanitised HTML with relative links and images made absolute. With link_images_to, an image
    # which is not linked, or only linked to its own full-size file, links to that URL instead.
    def render(markdown, link_images_to: nil)
      return ''.html_safe if markdown.blank?

      fragment = fragment_for(markdown)
      # Images are linked first, while a file and its full-size link can still be matched by their app URLs
      link_images(fragment, link_images_to) if link_images_to
      fragment.css('[href], [src]').each { |element| absolutise(element) }

      ActionController::Base.helpers.sanitize(fragment.to_html, tags: ALLOWED_TAGS, attributes: ALLOWED_ATTRIBUTES)
    end

    # Makes the relative links and images in already rendered HTML absolute, keeping all of its elements
    def absolutise_links(html)
      fragment = Nokogiri::HTML5.fragment(html)
      fragment.css('[href], [src]').each { |element| absolutise(element) }

      fragment.to_html
    end

    # Plain-English names of the unsupported things in the markdown, such as ["a table", "code"]
    def unsupported_elements(markdown)
      return [] if markdown.blank?

      elements = fragment_with_embeds(markdown).css('*').reject { |element| ALLOWED_TAGS.include?(element.name) }
      elements = elements.reject { |element| element.name == 'div' && element.at_css('iframe') }

      elements.map { |element| DESCRIPTIONS.fetch(element.name) { "an unsupported <#{element.name}> element" } }.uniq
    end

    private

    def link_images(fragment, url)
      fragment.css('img').each do |image|
        link = image.ancestors.find { |node| node.name == 'a' }

        if link.nil?
          link = image.add_next_sibling(fragment.document.create_element('a', href: url))
          link.add_child(image)
        elsif same_file?(link['href'], image['src'])
          link['href'] = url
        end
      end
    end

    def same_file?(href, src)
      return false if href.blank?
      return true if href == src

      file_id = href[STORED_FILE_PATH, 1]
      file_id.present? && file_id == src.to_s[STORED_FILE_PATH, 1]
    end

    # A video's thumbnail and link survive in an email, but it can't be played there, so treat it as the embed it is
    def fragment_with_embeds(markdown)
      fragment = fragment_for(markdown)
      fragment.css('.youtube-facade').each { |facade| facade.replace(fragment.document.create_element('iframe')) }
      fragment
    end

    def fragment_for(markdown)
      Nokogiri::HTML5.fragment(MarkdownRenderer.render(markdown))
    end

    def absolutise(element)
      %w[href src].each do |attribute|
        value = element[attribute]
        next unless value&.start_with?('/') && !value.start_with?('//')

        element[attribute] = DirectFileUrlService.url_for_path(value) || "#{base_url}#{value}"
      end
    end

    def base_url
      Rails.application.routes.url_helpers.root_url.chomp('/')
    end
  end
end
