# frozen_string_literal: true

# The area of a plot's polygon, as PostGIS measures it
module PlotArea
  extend ActiveSupport::Concern

  class_methods do
    # Measures every given plot in one query, rather than one each when their areas are shown
    def preload_areas(plots)
      plots = plots.to_a
      return if plots.empty?

      areas = unscoped.where(id: plots.map(&:id))
                      .pluck(:id, Arel.sql('ST_Area(geography(ST_SetSRID(plots.polygon, 4326)))')).to_h
      plots.each { |plot| plot.preloaded_area = areas.fetch(plot.id) }
    end
  end

  def preloaded_area=(square_metres)
    @area_memo = [polygon.as_json, Float(square_metres)]
  end

  def area
    wkt = polygon.as_json
    @area_memo = nil unless @area_memo&.first == wkt
    @area_memo ||= [wkt, calculate_area(wkt)]
    @area_memo.last
  end

  def area_formatted_metric
    square_metres = area
    if square_metres <= 100_000
      "#{format('%.1f', square_metres)} m²"
    else
      "#{format('%.2g', square_metres / 1_000_000)} km²"
    end
  end

  def area_formatted_acres
    "#{format('%.3f', area / 4046.86)} acres"
  end

  private

  # See https://gis.stackexchange.com/questions/153192
  def calculate_area(wkt)
    bind = ActiveRecord::Relation::QueryAttribute.new('polygon', wkt, ActiveModel::Type::String.new)
    Float(self.class.connection.select_value('SELECT ST_Area(geography(ST_GeomFromText($1::text, 4326)))', 'Plot Area', [bind]))
  end
end
