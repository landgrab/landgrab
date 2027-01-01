# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User do
  describe '#subscriptions_without_tile' do
    let(:user) { create(:user) }

    it 'includes active and trialing redeemed subscriptions without a tile' do
      active = create(:subscription, redeemer: user, stripe_status: 'active')
      trialing = create(:subscription, redeemer: user, stripe_status: 'trialing')

      expect(user.subscriptions_without_tile).to contain_exactly(active, trialing)
    end

    it 'excludes paused and cancelled subscriptions' do
      create(:subscription, redeemer: user, stripe_status: 'paused')
      create(:subscription, redeemer: user, stripe_status: 'canceled')

      expect(user.subscriptions_without_tile).to be_empty
    end

    it 'excludes subscriptions already linked to a tile' do
      create(:subscription, redeemer: user, tile: create(:tile))

      expect(user.subscriptions_without_tile).to be_empty
    end
  end

  describe '#subscriptions_by_project' do
    let(:user) { create(:user) }
    let(:project) { create(:project) }

    it 'lists the newest subscription first within a project' do
      older = create(:subscription, project:, subscriber: user)
      newer = create(:subscription, project:, subscriber: user)
      older.update!(updated_at: 1.minute.from_now) # an updated row moves to the end of an unordered query

      expect(user.subscriptions_by_project).to eq(project => [newer, older])
    end
  end

  describe '#display_name' do
    it 'uses the first name when present' do
      expect(build(:user, first_name: 'Freya').display_name).to eq('Freya')
    end

    it 'falls back to the email local part when the first name is blank' do
      expect(build(:user, first_name: '', email: 'freya.t@example.com').display_name).to eq('freya.t')
    end

    it 'falls back to the email local part when the first name is nil' do
      expect(build(:user, first_name: nil, email: 'freya.t@example.com').display_name).to eq('freya.t')
    end
  end

  describe '#subscription_for_plot' do
    let(:other_polygon) { 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.5))' }
    let(:user) { create(:user) }
    let(:plot) { create(:plot) }
    let(:tile) { create(:tile, plot:) }

    it 'returns the latest usable subscription in the plot, whether subscribed or redeemed' do
      create(:subscription, subscriber: user, tile:, stripe_status: 'canceled')
      latest = create(:subscription, redeemer: user, tile: create(:tile, plot:))

      expect(user.subscription_for_plot(plot)).to eq(latest)
    end

    it 'ignores subscriptions in other plots and unusable ones' do
      create(:subscription, subscriber: user, tile: create(:tile, plot: create(:plot, polygon: other_polygon)))
      create(:subscription, subscriber: user, tile:, stripe_status: 'canceled')

      expect(user.subscription_for_plot(plot)).to be_nil
    end

    it 'returns nil without a plot' do
      expect(user.subscription_for_plot(nil)).to be_nil
    end
  end

  describe '#subscription_for_project' do
    let(:other_polygon) { 'POLYGON ((0.01 51.5, 0.011 51.5, 0.011 51.501, 0.01 51.5))' }
    let(:user) { create(:user) }
    let(:project) { create(:project) }
    let(:tile) { create(:tile, plot: create(:plot, project:)) }

    it 'returns the latest usable subscription in any plot of the project' do
      create(:subscription, subscriber: user, tile:, stripe_status: 'paused')
      latest = create(:subscription, subscriber: user, tile: create(:tile, plot: create(:plot, project:, polygon: other_polygon)))

      expect(user.subscription_for_project(project)).to eq(latest)
    end

    it 'ignores subscriptions in other projects' do
      create(:subscription, subscriber: user, tile: create(:tile, plot: create(:plot, polygon: other_polygon)))

      expect(user.subscription_for_project(project)).to be_nil
    end

    it 'returns nil without a project' do
      expect(user.subscription_for_project(nil)).to be_nil
    end
  end

  describe '#viewed_post_ids' do
    it 'returns the distinct ids of posts the user has viewed' do
      user = create(:user)
      viewed = create(:post)
      create(:post)
      2.times { PostView.create!(user:, post: viewed) }

      expect(user.viewed_post_ids).to eq([viewed.id])
    end

    it 'is empty when nothing has been viewed' do
      expect(create(:user).viewed_post_ids).to eq([])
    end
  end

  describe '#generate_referral_token' do
    it 'assigns a referral token on create' do
      user = create(:user)

      expect(user.referral_token).to be_present
    end

    it 'generates a unique token when there is a collision' do
      existing = create(:user)
      allow(SecureRandom).to receive(:base36).and_return(existing.referral_token, 'uniquetoken1')

      new_user = create(:user)

      expect(new_user.referral_token).to eq 'uniquetoken1'
    end
  end

  describe '#normalize_names' do
    it 'normalizes entirely lowercased first and last names' do
      simon = create(:user, first_name: 'simon', last_name: 'lópez')

      expect(simon.first_name).to eq 'Simon'
      expect(simon.last_name).to eq 'López'
    end

    it 'normalizes entirely uppercased first and last names' do
      john = create(:user, first_name: 'JOHN', last_name: 'SMITH')

      expect(john.first_name).to eq 'John'
      expect(john.last_name).to eq 'Smith'
    end

    it 'copes with a missing first or last name' do
      user = create(:user, first_name: '', last_name: nil)

      expect(user).to be_persisted
      expect(user.full_name.strip).to eq ''
    end

    it 'capitalizes each word and hyphenated part' do
      user = create(:user, first_name: 'MARY ANN', last_name: 'smith-jones')

      expect(user).to have_attributes(first_name: 'Mary Ann', last_name: 'Smith-Jones')
    end

    it 'does not modify any already-capitalized first and last names' do
      gertrude = create(:user, first_name: 'gerTrüde', last_name: 'van Dyk')

      expect(gertrude.first_name).to eq 'gerTrüde'
      expect(gertrude.last_name).to eq 'van Dyk'
    end
  end

  describe '#auto_strip_attributes' do
    it 'trims whitespace on names' do
      user = build(:user, first_name: '  oscar  ', last_name: '  spacey')

      user.save!

      expect(user.first_name).to eq 'Oscar'
      expect(user.last_name).to eq 'Spacey'
    end
  end

  describe '#website_link_title' do
    it 'returns the website title when set' do
      user = build(:user, website_title: 'My Blog')
      expect(user.website_link_title).to eq 'My Blog'
    end

    it 'defaults to "Personal website" when blank' do
      user = build(:user, website_title: '')
      expect(user.website_link_title).to eq 'Personal website'
    end
  end

  describe 'website validations' do
    it 'accepts a valid https URL' do
      user = build(:user, website_url: 'https://example.com')
      expect(user).to be_valid
    end

    it 'accepts a valid http URL' do
      user = build(:user, website_url: 'http://example.com')
      expect(user).to be_valid
    end

    it 'rejects a URL without a scheme' do
      user = build(:user, website_url: 'example.com')
      expect(user).not_to be_valid
      expect(user.errors[:website_url]).to be_present
    end

    it 'accepts a blank website URL' do
      user = build(:user, website_url: '')
      expect(user).to be_valid
    end

    it 'accepts a blank website title' do
      user = build(:user, website_title: '')
      expect(user).to be_valid
    end
  end

  describe '#subscriptions_without_tile_in' do
    let(:user) { create(:user) }
    let(:project) { create(:project) }

    it 'includes usable, tile-less subscriptions in the project only' do
      mine = create(:subscription, redeemer: user, project:)
      create(:subscription, redeemer: user, project: create(:project))
      create(:subscription, redeemer: user, project:, stripe_status: 'canceled')

      expect(user.subscriptions_without_tile_in(project)).to contain_exactly(mine)
    end
  end

  describe '#used_free_trial?' do
    let(:user) { create(:user) }

    it 'is false with no subscriptions' do
      expect(user).not_to be_used_free_trial
    end

    it 'is false when they have only paid subscriptions' do
      create(:subscription, subscriber: user)

      expect(user).not_to be_used_free_trial
    end

    it 'is true when a subscription they pay for began as a free trial, even once it is paid' do
      create(:subscription, subscriber: user, trial_started_at: 1.month.ago, stripe_status: 'active')

      expect(user).to be_used_free_trial
    end

    it 'is false for someone who only redeems a trial subscription' do
      create(:subscription, redeemer: user, subscriber: create(:user), trial_started_at: 1.month.ago)

      expect(user).not_to be_used_free_trial
    end
  end

  describe '.find_from_param' do
    it 'finds a username whatever case it is typed in' do
      user = create(:user, username: 'SamW')

      expect(described_class.find_from_param('samw')).to eq user
    end

    it 'finds nobody for a blank username' do
      create(:user, username: nil)

      expect(described_class.find_from_param('')).to be_nil
    end
  end

  describe '#subscribed_to_project?' do
    let(:user) { create(:user) }
    let(:project) { create(:project) }

    it 'is true with a usable subscription in the project, paid for or redeemed' do
      create(:subscription, redeemer: user, project:, stripe_status: :past_due)

      expect(user.subscribed_to_project?(project)).to be true
    end

    it 'is false with only a cancelled one, or one in another project' do
      create(:subscription, subscriber: user, project:, stripe_status: :canceled)
      create(:subscription, subscriber: user, project: create(:project, title: 'Other'))

      expect(user.subscribed_to_project?(project)).to be false
    end
  end
end
