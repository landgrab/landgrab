# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Tile do
  let(:tile_params) { { w3w: 'aaa.bbb.ccc', southwest: 1, northeast: 1 } }
  let(:tile) { described_class.new(tile_params) }

  it 'is valid by default' do
    expect(tile).to be_valid
  end

  describe '#validates w3w' do
    it 'rejects two-word what3words' do
      tile.w3w = 'two.words'

      tile.validate

      expect(tile.errors[:w3w]).to include('format should be a.b.c')
    end

    it 'rejects extra what3words text' do
      tile.w3w = 'something//one.two.three|garbage'

      tile.validate

      expect(tile.errors[:w3w]).to include('format should be a.b.c')
    end
  end

  describe '#to_geojson' do
    it 'includes the plot the tile belongs to, so maps can group tiles by plot' do
      plot = create(:plot)
      tile = create(:tile, plot:)

      expect(JSON.parse(tile.to_geojson)['properties']).to include('plot_id' => plot.id)
    end
  end

  describe '#viewable_by?' do
    subject(:viewable) { tile.viewable_by?(user) }

    let(:user) { create(:user) }
    let(:tile) { create(:tile) }
    let(:subscription) { create(:subscription, subscriber: user, tile:) }

    before { subscription }

    it 'returns true if tile subscribed' do
      expect(viewable).to be true
    end

    it 'returns false if tile unsubscribed' do
      subscription.destroy
      tile.reload

      expect(viewable).to be false
    end

    it 'returns true for the redeemer of a gifted tile' do
      subscription.update!(subscriber: create(:user), redeemer: user)
      tile.reload

      expect(viewable).to be true
    end

    it 'returns false if the subscription is cancelled' do
      subscription.update!(stripe_status: 'canceled')
      tile.reload

      expect(viewable).to be false
    end

    it 'returns true if the subscription is past due' do
      subscription.update!(stripe_status: 'past_due')
      tile.reload

      expect(viewable).to be true
    end

    it 'returns false if tile subscribed by another user' do
      subscription.update!(subscriber: create(:user))
      tile.reload

      expect(viewable).to be false
    end
  end

  describe '#relevant_posts' do
    let(:project) { create(:project) }
    let(:plot) { create(:plot, project:) }
    let(:tile) { create(:tile, plot:) }

    def post_for(postable, published_at: 1.day.ago)
      create(:post, published_at:).tap { |post| create(:post_association, post:, postable:) }
    end

    it 'includes published posts on the tile, its plot and its project, newest first' do
      on_tile = post_for(tile, published_at: 3.days.ago)
      on_plot = post_for(plot, published_at: 1.day.ago)
      on_project = post_for(project, published_at: 2.days.ago)

      expect(tile.relevant_posts).to eq [on_plot, on_project, on_tile]
    end

    it 'excludes unpublished and future-dated posts' do
      post_for(tile, published_at: nil)
      post_for(plot, published_at: 1.day.from_now)

      expect(tile.relevant_posts).to be_empty
    end

    it 'excludes posts on sibling tiles' do
      post_for(create(:tile, plot:))

      expect(tile.relevant_posts).to be_empty
    end

    it 'does not duplicate a post associated at several levels' do
      post = post_for(tile)
      create(:post_association, post:, postable: plot)

      expect(tile.relevant_posts).to eq [post]
    end

    it 'works for a tile without a plot' do
      orphan = create(:tile)
      post = post_for(orphan)

      expect(orphan.relevant_posts).to eq [post]
    end
  end

  describe '.random' do
    let(:plot) { create(:plot) }

    it 'returns nil when no tiles are available' do
      create(:subscription, tile: create(:tile, plot:))

      expect(described_class.available.random).to be_nil
    end

    it 'only ever returns available tiles' do
      create(:subscription, tile: create(:tile, plot:))
      available = create(:tile, plot:)

      expect(Array.new(5) { described_class.available.random }).to all(eq(available))
    end

    it 'respects the scope it is called on' do
      other_plot = create(:plot, polygon: 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.501, 0.01 51.5))')
      create(:tile, plot: other_plot)
      in_plot = create(:tile, plot:)

      expect(Array.new(5) { plot.tiles.available.random }).to all(eq(in_plot))
    end

    it 'can return any available tile' do
      tiles = create_list(:tile, 3, plot:)

      expect(Array.new(60) { described_class.available.random }.uniq).to match_array(tiles)
    end
  end
end
