# frozen_string_literal: true

# Builds wpmz/template.kml, the editable description of a tile video route part, for TileVideoRouteKmzService.
# Heights are relative to the takeoff point.
class TileVideoRouteTemplateKmlService
  class << self
    def call(part)
      TileVideoRouteWpml.document do |xml|
        xml.Document do
          xml['wpml'].author 'Landgrab'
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
      xml['wpml'].templateType 'waypoint'
      xml['wpml'].templateId 0
      xml['wpml'].waylineCoordinateSysParam do
        xml['wpml'].coordinateMode 'WGS84'
        xml['wpml'].heightMode 'relativeToStartPoint'
        xml['wpml'].positioningType 'GPS'
      end
      xml['wpml'].autoFlightSpeed TileVideoRoutePlanner::HIGH_TRANSIT_SPEED
      xml['wpml'].gimbalPitchMode 'usePointSetting'
      xml['wpml'].globalWaypointHeadingParam { xml['wpml'].waypointHeadingMode TileVideoRouteWpml::HEADING_MODE }
      xml['wpml'].globalWaypointTurnMode TileVideoRouteWpml::TURN_MODE
      xml['wpml'].globalUseStraightLine 1
    end

    def placemark(xml, waypoint, index)
      xml.Placemark do
        TileVideoRouteWpml.point(xml, waypoint)
        xml['wpml'].index index
        # Heights are relative to the takeoff point, so there is no separate ellipsoid height to give
        xml['wpml'].ellipsoidHeight waypoint.height
        xml['wpml'].height waypoint.height
        xml['wpml'].useGlobalHeight 0
        xml['wpml'].useGlobalSpeed 0
        xml['wpml'].waypointSpeed waypoint.speed
        xml['wpml'].useGlobalHeadingParam 1
        xml['wpml'].useGlobalTurnParam 1
        xml['wpml'].useStraightLine 1
        xml['wpml'].gimbalPitchAngle TileVideoRouteWpml::GIMBAL_PITCH_DEGREES
        TileVideoRouteWpml.action_group(xml, waypoint, index)
      end
    end
  end
end
