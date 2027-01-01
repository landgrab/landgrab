# frozen_string_literal: true

# The width and height to give an <img> of an uploaded image, so the browser keeps room for it
# while it loads and the page doesn't jump. Active Storage records them when it analyses the
# upload; until it has, there are none to give.
class ImageDimensions
  class << self
    # limit is the [width, height] of a resize_to_limit variant, when one is being shown
    def of(attachment, limit: nil)
      width, height = attachment.blob.metadata.values_at('width', 'height')
      return {} unless width && height

      scale = limit ? [limit.first.fdiv(width), limit.last.fdiv(height), 1].min : 1

      { width: (width * scale).round, height: (height * scale).round }
    end
  end
end
