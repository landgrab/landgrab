# frozen_string_literal: true

module PostsHelper
  EXCERPT_ALLOWED_TAGS = (
    Rails::HTML5::SafeListSanitizer.allowed_tags.to_a + %w[table thead tbody tr th td iframe]
  ).freeze
  EXCERPT_ALLOWED_ATTRIBUTES = (
    Rails::HTML5::SafeListSanitizer.allowed_attributes.to_a +
    %w[width height frameborder allow allowfullscreen title]
  ).freeze

  def markdown(text)
    return if text.blank?

    DirectFileUrlService.link_directly(MarkdownRenderer.render(text)).html_safe # rubocop:disable Rails/OutputSafety
  end

  def markdown_unlinked(text)
    return if text.blank?

    html = MarkdownUnlinkedRenderer.render_unlinked(text)
    DirectFileUrlService.link_directly(html).html_safe # rubocop:disable Rails/OutputSafety
  end

  # A short preview of markdown for list cards. The markdown source is truncated (as a plain,
  # unsafe string) before rendering, and the rendered HTML is sanitised afterwards, so a cut that
  # lands mid-tag cannot leave broken markup behind or let a script through.
  def markdown_excerpt(text, length:)
    return if text.blank?

    html = MarkdownUnlinkedRenderer.render_unlinked(text.to_s.truncate(length))
    sanitize(DirectFileUrlService.link_directly(html), tags: EXCERPT_ALLOWED_TAGS, attributes: EXCERPT_ALLOWED_ATTRIBUTES)
  end

  # The words of some markdown without its syntax or images, for places which can only show plain text
  def markdown_plain_text(text)
    return if text.blank?

    # strip_tags leaves entities behind, which whatever shows this would not decode
    CGI.unescapeHTML(strip_tags(MarkdownUnlinkedRenderer.render_unlinked(text))).squish
  end

  # A description of a page for link previews and search results; nil when there are no words to use
  def share_description(markdown_text)
    markdown_plain_text(markdown_text)&.truncate(155, separator: ' ').presence
  end

  # Turns each ///what3words address of a known tile into a markdown link to that tile
  def linkify_tiles(string)
    tiles_by_w3w = Post.new(body: string).mentioned_tiles.index_by(&:w3w)

    # Each address is matched whole, so one that merely starts with a tile's address is left alone
    string.gsub(Post::W3W_REGEX) do |address|
      tile = tiles_by_w3w[Regexp.last_match(1).downcase]
      tile ? "[#{address}](#{Rails.application.routes.url_helpers.tile_url(tile)})" : address
    end
  end

  # The post's own hero image is only shown to viewers, so it is only used when `viewable`.
  # Otherwise fall back to the hero image of the post's only project, then the site default.
  def post_og_image_url(post, viewable:)
    post_hero_image_url(post, viewable) || project_hero_image_url(post) || ENV.fetch('SITE_HERO_IMAGE_URL', nil)
  end

  # Where a link preview can fetch a project's or plot's hero image; nil when it only has a placeholder
  def hero_image_share_url(record)
    return if record.hero_image_placeholder?

    image = record.hero_image_for_display(:share)
    image.respond_to?(:variation) ? polymorphic_url(image) : image
  end

  def render_post_published_state(post)
    capture do
      if post.published_at.present?
        if post.published_at.future?
          concat(content_tag(:span, 'SCHEDULED', class: 'badge bg-warning'))
        else
          concat(content_tag(:span, 'PUBLISHED', class: 'badge bg-success'))
        end
        concat(' ')
        concat(post.published_at.to_fs(:admin_timestamp))
      else
        concat(content_tag(:span, 'DRAFT', class: 'badge bg-danger'))
        concat(' (not scheduled)')
      end
    end
  end

  private

  def post_hero_image_url(post, viewable)
    return unless viewable && LandgrabService.attachments_enabled? && post.hero_image.attached?

    polymorphic_url(post.hero_image)
  end

  def project_hero_image_url(post)
    projects = post.associated_projects.limit(2).to_a
    hero_image_share_url(projects.first) if projects.one?
  end
end
