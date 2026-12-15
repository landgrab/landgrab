# frozen_string_literal: true

# Builds wpmz/waylines.wpml, the executable description of a tile video route part, for TileVideoRouteKmzService.
# Heights are relative to the takeoff point.
class TileVideoRouteWaylinesWpmlService
  class << self
    def call(part)
      TileVideoRouteWpml.document do |xml|
        xml.Document do
          TileVideoRouteWpml.mission_config(xml)
          xml.Folder do
            folder_settings(xml)
            part.waypoints.each_with_index { |waypoint, index| placemark(xml, waypoint, index) }
          end
        end
      end
    end

    private

    def folder_settings(xml)
      xml['wpml'].templateId 0
      xml['wpml'].executeHeightMode 'relativeToStartPoint'
      xml['wpml'].waylineId 0
      xml['wpml'].autoFlightSpeed TileVideoRoutePlanner::HIGH_TRANSIT_SPEED
    end

    def placemark(xml, waypoint, index)
      xml.Placemark do
        TileVideoRouteWpml.point(xml, waypoint)
        xml['wpml'].index index
        xml['wpml'].executeHeight waypoint.height
        xml['wpml'].waypointSpeed waypoint.speed
        xml['wpml'].waypointHeadingParam { xml['wpml'].waypointHeadingMode TileVideoRouteWpml::HEADING_MODE }
        xml['wpml'].waypointTurnParam do
          xml['wpml'].waypointTurnMode TileVideoRouteWpml::TURN_MODE
          xml['wpml'].waypointTurnDampingDist 0
        end
        xml['wpml'].useStraightLine 1
        TileVideoRouteWpml.action_group(xml, waypoint, index)
      end
    end
  end
end
