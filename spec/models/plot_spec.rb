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

    it 'is invalid when a new plot overlaps the only other plot' do
      neighbour = create(:plot, title: 'Neighbour')
      other = build(:plot, polygon: neighbour.polygon.as_text)

      expect(other).not_to be_valid
      expect(other.errors[:polygon].first).to include('intersects with other plot(s) - Neighbour')
    end

    it 'is invalid when the polygon overlaps another plot' do
      neighbour = create(:plot, title: 'Neighbour')
      other = create(:plot, polygon: 'POLYGON ((10 10, 10.001 10, 10.001 10.001, 10 10.001, 10 10))')

      other.polygon = neighbour.polygon.as_text

      expect(other).not_to be_valid
      expect(other.errors[:polygon].first).to include('intersects with other plot(s) - Neighbour')
    end
  end

  def area_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 if payload[:name] == 'Plot Area' }
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record', &)
    count
  end

  describe 'area formatting' do
    it 'measures the area in square metres' do
      plot.polygon = 'POLYGON ((0 0, 0.001 0, 0.001 0.001, 0 0.001, 0 0))'

      expect(plot.area).to be_within(1).of(12_309.07)
    end

    it 'updates the area when the polygon changes' do
      plot.polygon = 'POLYGON ((0 0, 0.001 0, 0.001 0.001, 0 0.001, 0 0))'
      small = plot.area
      plot.polygon = 'POLYGON ((0 0, 0.002 0, 0.002 0.002, 0 0.002, 0 0))'

      expect(plot.area).to be_within(10).of(small * 4)
    end

    it 'queries the area once for repeated calls with the same polygon' do
      plot.polygon = 'POLYGON ((0 0, 0.001 0, 0.001 0.001, 0 0.001, 0 0))'

      expect(area_queries { [plot.area, plot.area_formatted_metric, plot.area_formatted_acres] }).to eq 1
    end

    it 'formats the area in square metres and acres' do
      plot.polygon = 'POLYGON ((0 0, 0.001 0, 0.001 0.001, 0 0.001, 0 0))'

      expect(plot.area_formatted_metric).to eq '12309.1 m²'
      expect(plot.area_formatted_acres).to eq '3.042 acres'
    end

    it 'formats small areas in square metres' do
      allow(plot).to receive(:area).and_return(1234.56)

      expect(plot.area_formatted_metric).to eq '1234.6 m²'
    end

    it 'formats larger areas in square kilometres' do
      allow(plot).to receive(:area).and_return(500_000.0)

      expect(plot.area_formatted_metric).to eq '0.5 km²'
    end

    it 'still returns a string for areas above one square kilometre' do
      allow(plot).to receive(:area).and_return(2_500_000.0)

      expect(plot.area_formatted_metric).to eq '2.5 km²'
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
      subscription.destroy!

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

  describe '#relevant_posts' do
    let(:project) { create(:project) }
    let(:plot) { create(:plot, project:) }

    def post_for(postable, published_at: 1.day.ago)
      create(:post, published_at:).tap { |post| create(:post_association, post:, postable:) }
    end

    it 'includes published posts on the plot and its project, newest first' do
      on_plot = post_for(plot, published_at: 2.days.ago)
      on_project = post_for(project, published_at: 1.day.ago)

      expect(plot.relevant_posts).to eq [on_project, on_plot]
    end

    it 'excludes unpublished and future-dated posts' do
      post_for(plot, published_at: nil)
      post_for(project, published_at: 1.day.from_now)

      expect(plot.relevant_posts).to be_empty
    end

    it 'excludes posts on other plots and tiles' do
      other_polygon = 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.5))'
      post_for(create(:plot, project:, polygon: other_polygon))
      post_for(create(:tile, plot:))

      expect(plot.relevant_posts).to be_empty
    end

    it 'does not duplicate a post associated with both the plot and its project' do
      post = post_for(plot)
      create(:post_association, post:, postable: project)

      expect(plot.relevant_posts).to eq [post]
    end
  end

  describe '.random' do
    let(:project) { create(:project) }

    it 'returns nil when no plot has available tiles' do
      create(:subscription, tile: create(:tile, plot: create(:plot, project:)))

      expect(project.plots.with_available_tiles.random).to be_nil
    end

    it 'ignores plots without any tiles' do
      create(:plot, project:)

      expect(project.plots.with_available_tiles.random).to be_nil
    end

    it 'only returns plots that have available tiles' do
      create(:subscription, tile: create(:tile, plot: create(:plot, project:)))
      with_available = create(:plot, project:, polygon: 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.501, 0.01 51.5))')
      create(:tile, plot: with_available)

      expect(Array.new(5) { project.plots.with_available_tiles.random }).to all(eq(with_available))
    end
  end

  describe '#random_available_tile' do
    let(:plot) { create(:plot) }

    it 'returns nil when the plot has no available tiles' do
      create(:subscription, tile: create(:tile, plot:))

      expect(plot.random_available_tile).to be_nil
    end

    it 'returns one of the plot\'s available tiles' do
      create(:subscription, tile: create(:tile, plot:))
      available = create(:tile, plot:)

      expect(plot.random_available_tile).to eq(available)
    end
  end

  describe 'admin links' do
    it 'rejects a link to an admin page in the description' do
      plot = build(:plot, description: '[here](/admin/plots/1)')

      expect(plot).not_to be_valid
      expect(plot.errors[:description]).to be_present
    end
  end
end
