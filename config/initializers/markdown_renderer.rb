# frozen_string_literal: true

# https://stackoverflow.com/a/68098687/1323144
class MarkdownRenderer
  class << self
    def markdown
      # rubocop:disable-next Style/ClassVars
      @@markdown ||= Redcarpet::Markdown.new(
        renderer,
        autolink: true,
        fenced_code_blocks: true,
        no_intra_emphasis: true,
        space_after_headers: true,
        tables: true
      )
    end

    def renderer
      MarkdownCustomRenderer.new(
        escape_html: false,
        hard_wrap: true,
        safe_links_only: true
      )
    end

    delegate :render, to: :markdown
  end
end
