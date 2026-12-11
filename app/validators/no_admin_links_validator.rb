# frozen_string_literal: true

# Rejects Markdown that links to a page under /admin (relative, or on this app's own host), because only admins can
# open those pages, so subscribers would hit a dead end. Links are read from the rendered HTML so that every kind of
# link is covered (inline, reference-style, autolinks, images and raw HTML).
#
# Only checked when the attribute has changed, so a record that already contains such a link can still be edited
# for other reasons until someone touches the text itself.
class NoAdminLinksValidator < ActiveModel::EachValidator
  ADMIN_PATH = %r{\A/admin(?=/|\z)}
  HOW_TO_FIX = "Link to the public page instead: open the page in the admin and use its public link, or for posts, plots, tiles, projects and teams just remove '/admin' from the link."

  def validate_each(record, attribute, value)
    return if value.blank? || !record.attribute_changed?(attribute)

    admin_links(value).each do |link|
      record.errors.add(attribute, "contains a link to an admin page (#{link}), which subscribers can't open. #{HOW_TO_FIX}")
    end
  end

  private

  def admin_links(markdown)
    html = Nokogiri::HTML.fragment(MarkdownRenderer.render(markdown))
    html.css('a[href], img[src], iframe[src]').filter_map { |node| node['href'] || node['src'] }.uniq.select { |target| admin_link?(target) }
  end

  def admin_link?(target)
    uri = URI.parse(target.strip)
    ADMIN_PATH.match?(uri.path.to_s) && (uri.host.nil? || uri.host.casecmp?(own_host))
  rescue URI::InvalidURIError
    false
  end

  def own_host
    Rails.application.routes.default_url_options[:host].to_s
  end
end
