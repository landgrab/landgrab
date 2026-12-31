# frozen_string_literal: true

# Builds a KML file of the area a drone should fly to survey a plot, for importing into DJI Pilot 2
# as a mapping mission. See docs/DRONE_CAPTURE.md.
class PlotFlightAreaKmlService
  # Negative, so the flight area sits inside the plot's outline
  MARGIN_METRES = -5

  class << self
    # nil when the plot is too narrow to leave a single area once inset
    def call(plot)
      ring = ring_coordinates(plot)
      return if ring.nil?

      name = "#{plot.title} flight area"
      coordinates = ring.map { |lng, lat| "#{lng},#{lat},0" }.join(' ')

      Nokogiri::XML::Builder.new(encoding: 'UTF-8') do |xml|
        xml.kml(xmlns: 'http://www.opengis.net/kml/2.2') do
          xml.Document do
            xml.name name
            xml.Placemark do
              xml.name name
              xml.Polygon { xml.outerBoundaryIs { xml.LinearRing { xml.coordinates coordinates } } }
            end
          end
        end
      end.to_xml
    end

    private

    # The plot's outline offset by the margin, as [longitude, latitude] pairs
    def ring_coordinates(plot)
      sql = <<~SQL.squish
        SELECT ST_AsGeoJSON(ST_Buffer(geography(ST_GeomFromText($1::text, 4326)), $2::float)::geometry, 7)
      SQL
      binds = [
        ActiveRecord::Relation::QueryAttribute.new('polygon', plot.polygon.as_json, ActiveModel::Type::String.new),
        ActiveRecord::Relation::QueryAttribute.new('margin', MARGIN_METRES, ActiveModel::Type::Float.new)
      ]
      area = JSON.parse(Plot.connection.select_value(sql, 'Plot Flight Area', binds))
      # Insetting can leave nothing (an empty Polygon) or split the plot into a MultiPolygon
      area.fetch('coordinates').first if area.fetch('type') == 'Polygon'
    end
  end
end
