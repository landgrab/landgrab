# frozen_string_literal: true

# Builds a KMZ file (a ZIP of DJI's WPML route files) for one part of a tile video route, for importing into DJI Pilot 2
# as a waypoint mission on a Mavic 3 Enterprise. Both route files are written, as DJI's own tools do. See
# docs/DRONE_CAPTURE.md.
class TileVideoRouteKmzService
  class << self
    def call(part)
      Zip::OutputStream.write_buffer do |zip|
        zip.put_next_entry('wpmz/template.kml')
        zip.write(TileVideoRouteTemplateKmlService.call(part))
        zip.put_next_entry('wpmz/waylines.wpml')
        zip.write(TileVideoRouteWaylinesWpmlService.call(part))
      end.string
    end
  end
end
