# frozen_string_literal: true

# https://stackoverflow.com/a/68098687/1323144
class MarkdownUnlinkedRenderer
  class << self
    def markdown_unlinked
      # rubocop:disable-next Style/ClassVars
      @@markdown ||= Redcarpet::Markdown.new(
        renderer_unlinked,
        # NOTE: Autolink still required for handling YouTube embeds
        autolink: true,
        fenced_code_blocks: true,
        no_intra_emphasis: true,
        space_after_headers: true,
        tables: true
      )
    end

    def renderer_unlinked
      MarkdownCustomUnlinkedRenderer.new(
        escape_html: false,
        hard_wrap: true
      )
    end

    def render_unlinked(text)
      markdown_unlinked.render(text)
    end
  end
end
