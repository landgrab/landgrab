# frozen_string_literal: true

# Rejects Markdown containing an internal link (relative, or on this app's own host) that subscribers couldn't use:
#
# - an admin link (a page under /admin), which only admins can open, or
# - a broken link, which matches no page or names a record that doesn't exist.
#
# Links are read from the rendered HTML so that every kind of link is covered (inline, reference-style, autolinks,
# images and raw HTML). Only the path is checked, never over HTTP. A link to a page that exists but that the viewer may
# not see is fine: they get that page's normal unauthorised view.
#
# On save it only checks an attribute that has changed, so a record that already contains such a link can still be
# edited for other reasons until someone touches the text itself. `problems` checks any text regardless, for auditing.
class InternalLinksValidator < ActiveModel::EachValidator
  Problem = Data.define(:link, :message)

  ADMIN_PATH = %r{\A/admin(?=/|\z)}
  # Served by the asset pipeline rather than the router
  ASSET_PATH = %r{\A/assets/}
  HOW_TO_FIX_ADMIN_LINK = "Link to the public page instead: open the page in the admin and use its public link, or for posts, plots, tiles, projects and teams just remove '/admin' from the link."

  class << self
    def problems(markdown)
      return [] if markdown.blank?

      links(markdown).filter_map do |link|
        path = internal_path(link)
        next if path.nil?

        message = problem_message(link, path)
        Problem.new(link:, message:) if message
      end
    end

    private

    def links(markdown)
      html = Nokogiri::HTML.fragment(MarkdownRenderer.render(markdown))
      html.css('a[href], img[src], iframe[src]').filter_map { |node| node['href'] || node['src'] }.uniq
    end

    # The path of a link to this site, or nil for anything else (other sites, mailto:, anchors, paths relative to a page)
    def internal_path(link)
      uri = URI.parse(link.strip)
      return unless uri.scheme.nil? || %w[http https].include?(uri.scheme.downcase)
      return unless uri.host.nil? || uri.host.casecmp?(own_host)

      uri.path.to_s if uri.path.to_s.start_with?('/')
    rescue URI::InvalidURIError
      nil
    end

    def problem_message(link, path)
      return "contains a link to an admin page (#{link}), which subscribers can't open. #{HOW_TO_FIX_ADMIN_LINK}" if ADMIN_PATH.match?(path)

      reason = broken_reason(path)
      "contains a broken link (#{link}): #{reason}" if reason
    end

    def broken_reason(path)
      return if ASSET_PATH.match?(path) || public_file?(path)

      missing_record_reason(Rails.application.routes.recognize_path(path))
    rescue ActionController::RoutingError
      'no page exists at that address'
    end

    def public_file?(path)
      Rails.public_path.join(path.delete_prefix('/')).file?
    end

    # Routes are matched to models by controller name (posts => Post), so new public pages are covered automatically.
    # Pages not addressed by a record (about, checkout...) have no model, so they only need to route.
    def missing_record_reason(route)
      model = route[:controller].to_s.classify.safe_constantize
      param = route[:id] || route[:username]
      return unless param && model.is_a?(Class) && model < ApplicationRecord

      record = model.find_from_param(param)
      return "no #{model.model_name.human.downcase} was found for '#{param}'" if record.nil?

      'that access link is not valid' unless access_key_valid?(record, route[:access_key])
    end

    def access_key_valid?(post, access_key)
      access_key.nil? || post.post_views.exists?(shared_access_key: access_key)
    end

    def own_host
      Rails.application.routes.default_url_options[:host].to_s
    end
  end

  def validate_each(record, attribute, value)
    return unless record.attribute_changed?(attribute)

    self.class.problems(value).each { |problem| record.errors.add(attribute, problem.message) }
  end
end
