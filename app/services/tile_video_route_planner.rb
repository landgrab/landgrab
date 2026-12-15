# frozen_string_literal: true

# Plans how a drone films a tile video of each given tile: a vertical move between LOW_HEIGHT and HIGH_HEIGHT directly
# above the tile's centre, with the camera looking straight down. See docs/DRONE_CAPTURE.md.
#
# Tiles are visited in rows from the north-west: west to east, then east to west on each row further south. To save
# battery the drone films in whichever direction matches the height it is already at: arriving high it films a
# descent, arriving low it films a climb. Descents are reversed in editing so every finished clip zooms out. Between
# tiles it stays low when the next tile is close, and otherwise crosses at HIGH_HEIGHT.
#
# The route is split into parts of at most TILES_PER_PART tiles, roughly one battery each, which are planned
# independently: every part starts with the drone at HIGH_HEIGHT.
class TileVideoRoutePlanner
  LOW_HEIGHT = 2 # metres above the takeoff point
  HIGH_HEIGHT = 20
  CLIP_SPEED = 2 # metres per second while filming
  HIGH_TRANSIT_SPEED = 5
  LOW_TRANSIT_SPEED = 2
  LOW_TRANSIT_MAX_GAP_METRES = 15
  TILES_PER_PART = 100
  METRES_PER_DEGREE_LATITUDE = 111_320.0
  ROW_PRECISION = 5 # decimal places of latitude (about a metre) by which tile centres count as the same row

  # One filmed tile. direction is :climb or :descent; a descent needs reversing to become a zoom out.
  Clip = Struct.new(:tile, :longitude, :latitude, :direction) do
    def reverse? = direction == :descent
  end

  # A point the drone flies to. speed is the speed of the leg that leaves it. action is nil, :start_record
  # (with the tile's clip) or :stop_record.
  Waypoint = Struct.new(:longitude, :latitude, :height, :speed, :action, :clip)

  Part = Struct.new(:number, :waypoints, :clips)

  class << self
    def call(tiles)
      sweep_order(tiles).each_slice(TILES_PER_PART).with_index(1).map do |part_tiles, number|
        plan_part(number, part_tiles)
      end
    end

    private

    def sweep_order(tiles)
      rows = tiles.group_by { |tile| centre(tile).last.round(ROW_PRECISION) }
      rows.sort_by { |latitude, _| -latitude }.each_with_index.flat_map do |(_, row), index|
        sorted = row.sort_by { |tile| centre(tile).first }
        index.even? ? sorted : sorted.reverse
      end
    end

    def plan_part(number, tiles)
      waypoints = []
      clips = []
      tiles.each do |tile|
        longitude, latitude = centre(tile)
        move_to(waypoints, longitude, latitude)
        clips << film(waypoints, tile, longitude, latitude)
      end
      Part.new(number:, waypoints:, clips:)
    end

    # Gets the drone above the given position at a height from which a clip can start, leaving the previous leg at a
    # speed that suits it.
    def move_to(waypoints, longitude, latitude)
      previous = waypoints.last
      return if previous.nil?

      if previous.height == LOW_HEIGHT && distance_metres(previous, longitude, latitude) > LOW_TRANSIT_MAX_GAP_METRES
        previous.speed = CLIP_SPEED
        waypoints << Waypoint.new(longitude: previous.longitude, latitude: previous.latitude, height: HIGH_HEIGHT, speed: HIGH_TRANSIT_SPEED)
      else
        previous.speed = previous.height == LOW_HEIGHT ? LOW_TRANSIT_SPEED : HIGH_TRANSIT_SPEED
      end
    end

    def film(waypoints, tile, longitude, latitude)
      start_height = waypoints.empty? || waypoints.last.height == HIGH_HEIGHT ? HIGH_HEIGHT : LOW_HEIGHT
      end_height = start_height == HIGH_HEIGHT ? LOW_HEIGHT : HIGH_HEIGHT
      clip = Clip.new(tile:, longitude:, latitude:, direction: start_height == HIGH_HEIGHT ? :descent : :climb)

      waypoints << Waypoint.new(longitude:, latitude:, height: start_height, speed: CLIP_SPEED, action: :start_record, clip:)
      waypoints << Waypoint.new(longitude:, latitude:, height: end_height, speed: HIGH_TRANSIT_SPEED, action: :stop_record, clip:)
      clip
    end

    # [longitude, latitude] of the middle of the tile
    def centre(tile)
      [(tile.southwest.x + tile.northeast.x) / 2, (tile.southwest.y + tile.northeast.y) / 2]
    end

    def distance_metres(waypoint, longitude, latitude)
      north = (latitude - waypoint.latitude) * METRES_PER_DEGREE_LATITUDE
      east = (longitude - waypoint.longitude) * METRES_PER_DEGREE_LATITUDE * Math.cos(latitude * Math::PI / 180)
      Math.hypot(north, east)
    end
  end
end
