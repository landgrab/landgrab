# frozen_string_literal: true

require 'csv'

# Builds a ZIP of everything needed to film the given tiles of a plot: one KMZ route per part for DJI Pilot 2 (see
# TileVideoRoutePlanner and TileVideoRouteKmzService) and a manifest.csv listing every clip in the order it is filmed,
# so footage named after a tile's What3Words address can be matched up and the descents reversed.
class TileVideoRouteExportService
  MANIFEST_HEADERS = %w[part order what3words latitude longitude direction reverse].freeze

  class << self
    # Returns nil when there are no tiles to film
    def call(tiles)
      parts = TileVideoRoutePlanner.call(tiles)
      return if parts.empty?

      Zip::OutputStream.write_buffer do |zip|
        parts.each do |part|
          zip.put_next_entry("part-#{part.number}-of-#{parts.size}.kmz")
          zip.write(TileVideoRouteKmzService.call(part))
        end
        zip.put_next_entry('manifest.csv')
        zip.write(manifest(parts))
      end.string
    end

    private

    def manifest(parts)
      CSV.generate do |csv|
        csv << MANIFEST_HEADERS
        parts.each do |part|
          part.clips.each.with_index(1) do |clip, order|
            csv << [part.number, order, clip.tile.w3w, clip.latitude, clip.longitude, clip.direction, clip.reverse? ? 'yes' : 'no']
          end
        end
      end
    end
  end
end
