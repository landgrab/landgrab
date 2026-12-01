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
end
