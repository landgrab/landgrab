# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Project do
  let(:project) { build(:project) }

  it 'is valid by default' do
    expect(project).to be_valid
  end

  describe 'slug' do
    it 'is generated from the title' do
      expect(create(:project, title: 'Wild Fens & Meadows').slug).to eq('wild-fens-meadows')
    end

    it 'is made unique when generated' do
      create(:project, title: 'Wild Fens')

      expect(create(:project, title: 'Wild Fens').slug).to eq('wild-fens-2')
    end

    it 'keeps counting for further duplicates' do
      create_list(:project, 2, title: 'Wild Fens')

      expect(create(:project, title: 'Wild Fens').slug).to eq('wild-fens-3')
    end

    it 'keeps an admin-chosen slug, tidied' do
      expect(create(:project, slug: 'Our Fens').slug).to eq('our-fens')
    end

    it 'is not regenerated when the title changes' do
      project = create(:project, title: 'Wild Fens')

      expect { project.update!(title: 'Wilder Fens') }.not_to change(project, :slug)
    end

    it 'must be unique when chosen' do
      create(:project, slug: 'fens')

      expect(build(:project, slug: 'fens')).not_to be_valid
    end

    it 'cannot be another project\'s hashid' do
      other = create(:project)

      expect(build(:project, slug: other.hashid.downcase)).not_to be_valid
    end

    it 'cannot be created with a hashid that an existing slug spells' do
      first = create(:project)
      create(:project, slug: described_class.encode_id(first.id + 2).downcase)

      expect { build(:project).save }.not_to change(described_class, :count)
    end

    it 'reports why the project could not be created' do
      first = create(:project)
      create(:project, slug: described_class.encode_id(first.id + 2).downcase)
      unlucky = build(:project)
      expect(unlucky.save).to be false
      expect(unlucky.errors[:base]).to include(a_string_including('try again'))
    end

    it 'can be created on retry' do
      first = create(:project)
      create(:project, slug: described_class.encode_id(first.id + 2).downcase)
      expect(build(:project).save).to be false

      expect(build(:project).save).to be true
    end

    it 'allows ordinary words that merely look like a hashid' do
      expect(build(:project, slug: 'marshes')).to be_valid
    end

    it 'is used in URLs, even while an unsaved edit is pending' do
      project = create(:project, slug: 'fens')
      project.slug = 'moors'

      expect(project.to_param).to eq('fens')
    end
  end

  describe '.find_from_param' do
    let!(:project) { create(:project, slug: 'fens') }

    it 'finds by slug' do
      expect(described_class.find_from_param('fens')).to eq(project)
    end

    it 'finds by hashid' do
      expect(described_class.find_from_param(project.hashid)).to eq(project)
    end

    it 'returns nil when nothing matches' do
      expect(described_class.find_from_param('nope')).to be_nil
    end

    it 'raises not found with the bang' do
      expect { described_class.find_from_param!('nope') }.to raise_error(ActiveRecord::RecordNotFound)
    end
  end

  describe '#viewable_by?' do
    subject(:viewable) { project.viewable_by?(user) }

    let(:user) { create(:user) }
    let(:plot) { create(:plot, project:) }
    let(:tile) { create(:tile, plot:) }
    let(:subscription) { create(:subscription, subscriber: user, tile:) }

    before { subscription }

    it 'returns true if tile subscribed' do
      expect(viewable).to be true
    end

    it 'returns false if tile unsubscribed' do
      subscription.destroy!
      tile.reload

      expect(viewable).to be false
    end

    it 'returns false if tile subscribed by another user' do
      subscription.update!(subscriber: create(:user))
      tile.reload

      expect(viewable).to be false
    end

    it 'returns true for the redeemer of a gifted tile' do
      subscription.update!(subscriber: create(:user), redeemer: user)

      expect(viewable).to be true
    end

    it 'returns false if the subscription is cancelled' do
      subscription.update!(stripe_status: 'canceled')

      expect(viewable).to be false
    end

    it 'returns true if the subscription is past due' do
      subscription.update!(stripe_status: 'past_due')

      expect(viewable).to be true
    end

    it 'returns false if tile assigned to different plot' do
      tile.plot.destroy! # avoid new plot conflicting with old plot's polygon
      tile.update!(plot: create(:plot))
      tile.reload

      expect(viewable).to be false
    end

    it 'returns false if plot assigned to different project' do
      plot.update!(project: create(:project))

      expect(viewable).to be false
    end
  end

  describe '#hero_image_for_display' do
    it 'returns the hero image URL when set' do
      project = build(:project, hero_image_url: 'https://example.com/hero.jpg')

      expect(project.hero_image_for_display).to eq 'https://example.com/hero.jpg'
    end

    it 'returns a wide placeholder with the title when blank' do
      project = build(:project, title: 'Big Wood', hero_image_url: nil)

      expect(project.hero_image_for_display).to eq 'https://placehold.co/800x400?text=Big%20Wood'
    end
  end

  describe '#logo_for_display' do
    it 'returns the logo URL when set' do
      project = build(:project, logo_url: 'https://example.com/logo.png')

      expect(project.logo_for_display).to eq 'https://example.com/logo.png'
    end

    it 'returns a square logo placeholder when blank' do
      project = build(:project, logo_url: '')

      expect(project.logo_for_display).to eq 'https://placehold.co/400x400?text=Logo'
    end
  end

  describe '.random' do
    it 'returns nil when there are no projects' do
      expect(described_class.where(slug: 'no-such-project').random).to be_nil
    end

    it 'returns one of the projects' do
      projects = create_list(:project, 2)

      expect(Array.new(40) { described_class.where(id: projects).random }.uniq).to match_array(projects)
    end
  end

  describe '#random_available_tile' do
    let(:project) { create(:project) }
    let(:full_plot) { create(:plot, project:) }
    let(:open_plot) { create(:plot, project:, polygon: 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.501, 0.01 51.5))') }

    it 'returns nil when no tile in the project is available' do
      create(:subscription, tile: create(:tile, plot: full_plot))

      expect(project.random_available_tile).to be_nil
    end

    it 'returns an available tile from the project' do
      create(:subscription, tile: create(:tile, plot: full_plot))
      available = create(:tile, plot: open_plot)

      expect(project.random_available_tile).to eq(available)
    end
  end

  %w[tile_reminder redemption_reminder subscription_confirmation].each do |prefix|
    describe "#{prefix} email" do
      let(:subject_field) { :"#{prefix}_subject" }
      let(:body_field) { :"#{prefix}_body" }

      it 'is valid with both a subject and a message' do
        expect(build(:project, subject_field => 'Hello', body_field => 'Come and choose')).to be_valid
      end

      it 'is valid with neither' do
        expect(build(:project, subject_field => nil, body_field => '')).to be_valid
      end

      it 'requires a message when only a subject is set' do
        project = build(:project, subject_field => 'Hello', body_field => ' ')

        expect(project).not_to be_valid
        expect(project.errors[body_field]).to be_present
      end

      it 'requires a subject when only a message is set' do
        project = build(:project, subject_field => nil, body_field => 'Come and choose')

        expect(project).not_to be_valid
        expect(project.errors[subject_field]).to be_present
      end
    end
  end

  describe 'admin links' do
    %i[description welcome_text subscriber_benefits tile_reminder_body redemption_reminder_body subscription_confirmation_body].each do |field|
      it "rejects a link to an admin page in #{field}" do
        project = build(:project, field => '[here](/admin/projects/1)')

        expect(project).not_to be_valid
        expect(project.errors[field]).to be_present
      end
    end
  end
end
