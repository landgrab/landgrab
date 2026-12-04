# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Post do
  let(:post) { build(:post) }

  it 'is valid by default' do
    expect(post).to be_valid
  end

  describe 'single-project rule' do
    let(:post) { create(:post) }
    let(:project) { create(:project) }
    let(:plot) { create(:plot, project:) }
    let(:other_plot) do
      create(:plot, project: create(:project),
                    polygon: 'POLYGON ((-1.02018 52.51576, -1.02002 52.51591, -1.01981 52.51558, -1.02018 52.51576))')
    end

    it 'allows a project, its plot and a tile in that plot together' do
      post.post_associations.create!(postable: project)
      post.post_associations.create!(postable: plot)

      expect(post.post_associations.build(postable: create(:tile, plot:))).to be_valid
    end

    it 'allows a team alongside a project' do
      post.post_associations.create!(postable: project)

      expect(post.post_associations.build(postable: create(:team))).to be_valid
    end

    it 'allows an orphaned tile alongside a project' do
      post.post_associations.create!(postable: project)

      expect(post.post_associations.build(postable: create(:tile))).to be_valid
    end

    it 'rejects a plot in a different project to the post' do
      post.post_associations.create!(postable: project)

      expect(post.post_associations.build(postable: other_plot)).not_to be_valid
    end

    it 'names the conflicting land and projects in the error' do
      post.post_associations.create!(postable: plot)
      association = post.post_associations.build(postable: other_plot).tap(&:validate)

      expect(association.errors.full_messages.to_sentence).to include("plot \"#{other_plot.title}\" is from project").and include("while plot \"#{plot.title}\" is from project \"#{project.title}\"")
    end

    it 'rejects a tile in a different project to the post' do
      post.post_associations.create!(postable: plot)

      expect(post.post_associations.build(postable: create(:tile, plot: other_plot))).not_to be_valid
    end

    it 'stays valid when already attached to land in two projects, so it can still be edited' do
      [plot, other_plot].each { |p| post.post_associations.build(postable: p).save!(validate: false) }

      expect(post.reload).to be_valid
    end
  end

  describe '#mentioned_tiles' do
    let(:tile) { create(:tile) }
    let(:body) { "Tile is ///#{tile.w3w} thanks" }

    before { post.body = body }

    it 'extracts tiles from w3w strings in body' do
      expect(post.mentioned_tiles.map(&:id)).to contain_exactly(tile.id)
    end
  end

  describe 'text search scopes' do
    %i[title body preview].each do |field|
      describe ".#{field}" do
        let!(:literal) { create(:post, field => 'abc_100%_done') }

        before { create(:post, field => 'abcX100Ydone') }

        it 'matches case-insensitively as a substring' do
          expect(described_class.public_send(field, 'ABC_')).to contain_exactly(literal)
        end

        it 'treats underscore and percent literally' do
          expect(described_class.public_send(field, 'c_100%_d')).to contain_exactly(literal)
        end

        it 'does not treat a lone percent as a wildcard' do
          expect(described_class.public_send(field, '%')).to contain_exactly(literal)
        end
      end
    end
  end
end
