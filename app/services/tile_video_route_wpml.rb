# frozen_string_literal: true

# The pieces of DJI's WPML route format shared by the two files of a tile video route (template.kml and waylines.wpml).
# See https://developer.dji.com/doc/cloud-api-tutorial/en/api-reference/dji-wpml/overview.html
class TileVideoRouteWpml
  KML_NAMESPACE = 'http://www.opengis.net/kml/2.2'
  WPML_NAMESPACE = 'http://www.dji.com/wpmz/1.0.2'
  MAVIC_3_ENTERPRISE = { drone: 77, drone_sub: 0, payload: 66 }.freeze # DJI's enum values for the M3E and its camera
  GIMBAL_PITCH_DEGREES = -90 # straight down
  LENS = 'wide'
  HEADING_MODE = 'fixed' # keep the nose where it is, as following the route means nothing on a vertical leg
  TURN_MODE = 'toPointAndStopWithDiscontinuityCurvature' # straight lines, stopping at every waypoint

  class << self
    # The kml document wrapping everything, which the block fills in
    def document(&)
      Nokogiri::XML::Builder.new(encoding: 'UTF-8') do |xml|
        xml.kml('xmlns' => KML_NAMESPACE, 'xmlns:wpml' => WPML_NAMESPACE, &)
      end.to_xml
    end

    def mission_config(xml)
      xml['wpml'].missionConfig do
        flight_settings(xml)
        drone_and_camera(xml)
      end
    end

    def point(xml, waypoint)
      xml.Point { xml.coordinates "#{waypoint.longitude},#{waypoint.latitude}" }
    end

    # What the drone does on reaching the waypoint: point the camera down and start recording, or stop recording.
    # Each recording is named with the tile's What3Words address, so the footage can be matched to its tile.
    def action_group(xml, waypoint, index)
      return if waypoint.action.nil?

      xml['wpml'].actionGroup do
        xml['wpml'].actionGroupId index
        xml['wpml'].actionGroupStartIndex index
        xml['wpml'].actionGroupEndIndex index
        xml['wpml'].actionGroupMode 'sequence'
        xml['wpml'].actionTrigger { xml['wpml'].actionTriggerType 'reachPoint' }
        if waypoint.action == :start_record
          point_camera_down(xml)
          start_recording(xml, waypoint.clip.tile.w3w)
        else
          stop_recording(xml)
        end
      end
    end

    private

    def flight_settings(xml)
      xml['wpml'].flyToWaylineMode 'safely'
      xml['wpml'].finishAction 'goHome'
      xml['wpml'].exitOnRCLost 'goContinue'
      xml['wpml'].executeRCLostAction 'hover'
      xml['wpml'].takeOffSecurityHeight TileVideoRoutePlanner::HIGH_HEIGHT
      xml['wpml'].globalTransitionalSpeed TileVideoRoutePlanner::HIGH_TRANSIT_SPEED
      xml['wpml'].globalRTHHeight TileVideoRoutePlanner::HIGH_HEIGHT
    end

    def drone_and_camera(xml)
      xml['wpml'].droneInfo do
        xml['wpml'].droneEnumValue MAVIC_3_ENTERPRISE[:drone]
        xml['wpml'].droneSubEnumValue MAVIC_3_ENTERPRISE[:drone_sub]
      end
      xml['wpml'].payloadInfo do
        xml['wpml'].payloadEnumValue MAVIC_3_ENTERPRISE[:payload]
        xml['wpml'].payloadPositionIndex 0
      end
    end

    def point_camera_down(xml)
      action(xml, 0, 'gimbalRotate') do
        xml['wpml'].gimbalRotateMode 'absoluteAngle'
        xml['wpml'].gimbalPitchRotateEnable 1
        xml['wpml'].gimbalPitchRotateAngle GIMBAL_PITCH_DEGREES
        xml['wpml'].gimbalRollRotateEnable 0
        xml['wpml'].gimbalRollRotateAngle 0
        xml['wpml'].gimbalYawRotateEnable 0
        xml['wpml'].gimbalYawRotateAngle 0
        xml['wpml'].gimbalRotateTimeEnable 0
        xml['wpml'].gimbalRotateTime 0
        xml['wpml'].payloadPositionIndex 0
      end
    end

    def start_recording(xml, file_suffix)
      action(xml, 1, 'startRecord') do
        xml['wpml'].payloadPositionIndex 0
        xml['wpml'].fileSuffix file_suffix
        xml['wpml'].payloadLensIndex LENS
        xml['wpml'].useGlobalPayloadLensIndex 0
      end
    end

    def stop_recording(xml)
      action(xml, 0, 'stopRecord') do
        xml['wpml'].payloadPositionIndex 0
        xml['wpml'].payloadLensIndex LENS
      end
    end

    def action(xml, id, function, &)
      xml['wpml'].action do
        xml['wpml'].actionId id
        xml['wpml'].actionActuatorFunc function
        xml['wpml'].actionActuatorFuncParam(&)
      end
    end
  end
end
