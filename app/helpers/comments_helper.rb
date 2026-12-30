# frozen_string_literal: true

module CommentsHelper
  # A comment's text as HTML: escaped, keeping its paragraphs and line breaks
  def render_comment_text(comment)
    simple_format(h(comment.text), {}, sanitize: false)
  end
end
