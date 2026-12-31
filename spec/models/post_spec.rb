# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Post do
  let(:post) { build(:post) }

  it 'is valid by default' do
    expect(post).to be_valid
  end

  # Posts only have a hero image where uploads are configured, which is decided as the class loads
  describe 'hero image', skip: (LandgrabService.attachments_enabled? ? false : 'attachments are not configured') do
    def attach(filename, content_type)
      post.hero_image.attach(io: StringIO.new('not really a file'), filename:, content_type:, identify: false)
    end

    it 'accepts an image' do
      attach('hero.png', 'image/png')

      expect(post).to be_valid
    end

    it 'rejects a file which is not an image' do
      attach('notes.pdf', 'application/pdf')

      expect(post).not_to be_valid
      expect(post.errors[:hero_image]).to eq(['must be a PNG, JPEG, WebP or GIF image'])
    end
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

  describe '#viewable_by?' do
    let(:post) { create(:post) }
    let(:project) { create(:project) }
    let(:plot) { create(:plot, project:) }
    let(:tile) { create(:tile, plot:) }
    let(:subscriber) { create(:user) }
    let(:redeemer) { create(:user) }
    let(:stranger) { create(:user) }

    def subscribe(status: 'active')
      create(:subscription, tile:, subscriber:, redeemer:, stripe_status: status)
    end

    %w[tile plot project].each do |level|
      context "when associated with the #{level}" do
        before do
          subscribe
          post.post_associations.create!(postable: public_send(level))
        end

        it 'is viewable by the subscriber and the redeemer, but not a stranger' do
          expect([subscriber, redeemer, stranger].map { |u| post.viewable_by?(u) }).to eq([true, true, false])
        end
      end
    end

    it 'is viewable by a member of an associated team only' do
      team = create(:team)
      member = create(:user, team:)
      post.post_associations.create!(postable: team)

      expect([member, stranger].map { |u| post.viewable_by?(u) }).to eq([true, false])
    end

    it 'is not viewable through a different team' do
      post.post_associations.create!(postable: create(:team))

      expect(post).not_to be_viewable_by(create(:user, team: create(:team)))
    end

    %w[active trialing past_due].each do |status|
      it "is viewable through a #{status} subscription" do
        subscribe(status:)
        post.post_associations.create!(postable: tile)

        expect(post).to be_viewable_by(subscriber)
      end
    end

    %w[canceled paused unpaid incomplete incomplete_expired].each do |status|
      it "is not viewable through a #{status} subscription" do
        subscribe(status:)
        post.post_associations.create!(postable: tile)

        expect(post).not_to be_viewable_by(subscriber)
      end
    end

    it 'is not viewable when it has no associations' do
      expect(post).not_to be_viewable_by(stranger)
    end

    it 'agrees with the viewers of the post' do
      subscribe
      post.post_associations.create!(postable: plot)

      expect(User.all.select { |u| post.viewable_by?(u) }).to match_array(post.viewers)
    end
  end

  describe '#mentioned_tiles' do
    let(:tile) { create(:tile) }
    let(:body) { "Tile is ///#{tile.w3w} thanks" }

    before { post.body = body }

    it 'matches a mention written with capitals' do
      post.body = "///#{tile.w3w.capitalize}"

      expect(post.mentioned_tiles).to contain_exactly(tile)
    end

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

  describe '#random_available_associated_tile' do
    let(:post) { create(:post) }
    let(:project) { create(:project) }
    let(:plot) { create(:plot, project:) }
    let!(:project_tile) { create(:tile, plot:) }

    it 'returns nil when the post has no associations' do
      expect(post.random_available_associated_tile).to be_nil
    end

    it 'returns nil when no associated tile is available' do
      create(:subscription, tile: project_tile)
      create(:post_association, post:, postable: project)

      expect(post.random_available_associated_tile).to be_nil
    end

    it 'falls back to the associated plots, then the associated projects' do
      create(:post_association, post:, postable: project)
      expect(post.random_available_associated_tile).to eq(project_tile)

      create(:post_association, post:, postable: plot)
      expect(post.random_available_associated_tile).to eq(project_tile)
    end

    it 'prefers directly associated available tiles' do
      direct = create(:tile, plot:)
      create(:post_association, post:, postable: project)
      create(:post_association, post:, postable: direct)

      expect(Array.new(5) { post.random_available_associated_tile }).to all(eq(direct))
    end

    it 'skips directly associated tiles that are unavailable' do
      taken = create(:subscription, tile: create(:tile, plot:)).tile
      create(:post_association, post:, postable: taken)
      create(:post_association, post:, postable: plot)

      expect(Array.new(5) { post.random_available_associated_tile }).to all(eq(project_tile))
    end
  end

  describe 'admin links' do
    %i[preview body].each do |field|
      it "rejects a link to an admin page in #{field}" do
        post[field] = '[here](/admin/posts/R4X9J6)'

        expect(post).not_to be_valid
        expect(post.errors[field]).to be_present
      end
    end
  end
end
