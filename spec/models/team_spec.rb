# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Team do
  describe '#team_tiles and #team_plots' do
    let(:team) { create(:team) }
    let(:member) { create(:user, team:) }
    let(:outsider) { create(:user) }
    let(:plot) { create(:plot) }
    let(:other_plot) { create(:plot, polygon: 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.5))') }
    let!(:active) { tile_subscribed(redeemer: member) }
    let!(:trialing) { tile_subscribed(redeemer: member, stripe_status: 'trialing') }

    def tile_subscribed(redeemer:, stripe_status: 'active', tile_plot: plot)
      create(:tile, plot: tile_plot).tap do |tile|
        create(:subscription, tile:, subscriber: outsider, redeemer:, stripe_status:)
      end
    end

    before do
      tile_subscribed(redeemer: member, stripe_status: 'canceled', tile_plot: other_plot)
      tile_subscribed(redeemer: outsider, tile_plot: other_plot)
      create(:tile, plot: other_plot)
    end

    it 'includes only tiles members redeem through a usable subscription' do
      expect(team.team_tiles).to contain_exactly(active, trialing)
    end

    it 'lists only the plots containing team tiles' do
      expect(team.team_plots).to contain_exactly(plot)
    end
  end

  it 'keeps the paragraphs and lists of its Markdown description' do
    team = create(:team, description: "  About us.\n\n- Planting\n- Surveys  ")

    expect(team.description).to eq "About us.\n\n- Planting\n- Surveys"
  end

  describe '#logo_for_display' do
    it 'returns the logo URL when set' do
      team = build(:team, logo_url: 'https://example.com/team-logo.png')

      expect(team.logo_for_display).to eq 'https://example.com/team-logo.png'
    end

    it 'returns a square logo placeholder when blank' do
      team = build(:team, logo_url: '')

      expect(team.logo_for_display).to eq 'https://placehold.co/400x400?text=Logo'
    end
  end

  describe 'website validation' do
    it 'accepts a full web address' do
      expect(build(:team, website: 'https://example.com')).to be_valid
    end

    it 'accepts a blank website' do
      expect(build(:team, website: '')).to be_valid
    end

    it 'rejects an address which would be followed as a link within this site' do
      team = build(:team, website: 'www.example.com')
      team.validate

      expect(team.errors[:website]).to contain_exactly('must be a valid URL, starting with http:// or https://')
    end
  end

  describe '#to_param' do
    it 'keeps pointing at the saved team while a new slug is unsaved' do
      create(:team, slug: 'taken')
      team = create(:team, slug: 'mine')

      expect(team.update(slug: 'taken')).to be(false)
      expect(team.to_param).to eq('mine')
    end

    it 'follows the slug once it is saved' do
      team = create(:team, slug: 'mine')
      team.update!(slug: 'renamed')

      expect(team.to_param).to eq('renamed')
    end
  end
end
