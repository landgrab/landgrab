# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Plot do
  let(:plot) { build(:plot) }

  it 'is valid by default' do
    expect(plot).to be_valid
  end

  it 'is invalid without a project' do
    plot.project = nil

    expect(plot).not_to be_valid
  end

  it 'handles polygon centroid' do
    # See https://github.com/landgrab/landgrab/issues/1
    expect(plot.polygon.methods).to include :centroid
  end

  describe 'polygon validations' do
    it 'is invalid when the polygon is too wide' do
      plot.polygon = 'POLYGON ((0 0, 0.006 0, 0.006 0.001, 0 0.001, 0 0))'

      expect(plot).not_to be_valid
      expect(plot.errors[:polygon]).to include('is too wide')
    end

    it 'is invalid when the polygon is too high' do
      plot.polygon = 'POLYGON ((0 0, 0.001 0, 0.001 0.006, 0 0.006, 0 0))'

      expect(plot).not_to be_valid
      expect(plot.errors[:polygon]).to include('is too high')
    end

    it 'is invalid when the polygon overlaps another plot' do
      neighbour = create(:plot, title: 'Neighbour')
      other = create(:plot, polygon: 'POLYGON ((10 10, 10.001 10, 10.001 10.001, 10 10.001, 10 10))')

      other.polygon = neighbour.polygon.as_text

      expect(other).not_to be_valid
      expect(other.errors[:polygon].first).to include('intersects with other plot(s) - Neighbour')
    end
  end

  describe 'area formatting' do
    it 'measures the area in square metres' do
      plot.polygon = 'POLYGON ((0 0, 0.001 0, 0.001 0.001, 0 0.001, 0 0))'

      expect(plot.area).to be_within(1).of(12_309.07)
    end

    it 'formats small areas in square metres' do
      allow(plot).to receive(:area).and_return(1234.56)

      expect(plot.area_formatted_unsquared).to eq '1234.6 m²'
    end

    it 'formats larger areas in square kilometres' do
      allow(plot).to receive(:area).and_return(500_000.0)

      expect(plot.area_formatted_unsquared).to eq '0.5 km²'
    end

    it 'still returns a string for areas above one square kilometre' do
      allow(plot).to receive(:area).and_return(2_500_000.0)

      expect(plot.area_formatted_unsquared).to eq '2.5 km²'
    end
  end

  describe '#viewable_by?' do
    let(:user) { create(:user) }
    let(:tile) { create(:tile, plot:) }

    it 'is true for the redeemer of a gifted tile' do
      create(:subscription, subscriber: create(:user), redeemer: user, tile:)

      expect(plot).to be_viewable_by(user)
    end

    it 'is false once the subscription is cancelled' do
      create(:subscription, subscriber: user, tile:, stripe_status: 'canceled')

      expect(plot).not_to be_viewable_by(user)
    end

    it 'is true while the subscription is past due' do
      create(:subscription, subscriber: user, tile:, stripe_status: 'past_due')

      expect(plot).to be_viewable_by(user)
    end
  end

  describe '#tiles_viewable_by' do
    subject(:tiles_subscribed) { plot.tiles_viewable_by(user) }

    let(:user) { create(:user) }
    let(:tile) { create(:tile, plot:) }
    let(:subscription) { create(:subscription, subscriber: user, tile:) }

    before { subscription }

    it 'returns subscribed tile' do
      expect(tiles_subscribed.ids).to contain_exactly(tile.id)
    end

    it 'excludes unsubscribed tiles' do
      subscription.destroy

      expect(tiles_subscribed.ids).to be_empty
    end

    it 'excludes tiles subscribed by another user' do
      subscription.update!(subscriber: create(:user))

      expect(tiles_subscribed.ids).to be_empty
    end
  end

  describe '#tiles_for_map' do
    subject(:tiles_for_map) { plot.tiles_for_map }

    let(:plot) { create(:plot) }
    let(:unavailable_tiles) { Array.new(3) { create(:subscription, tile: create(:tile, plot:)).tile } }
    let(:available_tiles) { create_list(:tile, 3, plot:) }

    before do
      stub_const('Plot::MAP_TILE_LIMIT', 4)
      stub_const('Plot::MAP_UNAVAILABLE_TILE_LIMIT', 2)
      unavailable_tiles
      available_tiles
      create(:tile, plot: create(:plot, polygon: 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.501, 0.01 51.5))'))
    end

    it 'samples up to the unavailable limit, filling the rest with available tiles' do
      expect([(tiles_for_map & unavailable_tiles).size, (tiles_for_map & available_tiles).size]).to eq([2, 2])
    end

    it 'fills the rest with available tiles when there are fewer unavailable ones' do
      unavailable_tiles.first(2).each { |tile| tile.update!(latest_subscription: nil) }

      expect([tiles_for_map.size, tiles_for_map.count(&:available?)]).to eq([4, 3])
    end
  end

  describe '#hero_image_for_display' do
    it 'returns the hero image URL when set' do
      plot = build(:plot, hero_image_url: 'https://example.com/hero.jpg')

      expect(plot.hero_image_for_display).to eq 'https://example.com/hero.jpg'
    end

    it 'returns a wide placeholder with the title when blank' do
      plot = build(:plot, title: 'North Field', hero_image_url: nil)

      expect(plot.hero_image_for_display).to eq 'https://placehold.co/800x400?text=North%20Field'
    end
  end
end
