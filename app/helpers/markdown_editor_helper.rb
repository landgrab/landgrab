# frozen_string_literal: true

# Markdown textareas that admin forms turn into rich text editors (see admin/shared/_markdown_editors).
#
# There are two types of editor. Both offer only what the text they edit can show:
# - :full is for text shown on the site, which can use anything our Markdown renderer supports
# - :email is for text that also goes into emails, which can only use what EmailMarkdownService supports
module MarkdownEditorHelper
  TOOLBARS = {
    full: [
      %w[heading bold italic],
      %w[hr quote],
      %w[ul ol indent outdent],
      %w[table image link]
    ],
    email: [
      %w[bold italic],
      %w[ul ol],
      %w[link image]
    ]
  }.freeze

  # A textarea for a Markdown field. min_height is how tall (in pixels) its editor starts, growing with
  # the text. youtube_thumbnails swaps YouTube links in the text for their thumbnail images, which needs
  # the form's editors to have a media library.
  def markdown_text_area(form, method, type:, min_height:, **options)
    raise ArgumentError, "Unknown editor type: #{type.inspect}" unless TOOLBARS.key?(type)

    data = { markdown_editor: type, markdown_editor_min_height: min_height }
    data[:markdown_editor_youtube_thumbnails] = true if options.delete(:youtube_thumbnails)

    form.text_area(method, **options, data: data.merge(options.fetch(:data, {})))
  end
end
