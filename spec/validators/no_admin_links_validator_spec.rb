# frozen_string_literal: true

require 'rails_helper'

RSpec.describe NoAdminLinksValidator do
  let(:model) do
    Class.new do
      include ActiveModel::Model
      include ActiveModel::Attributes
      include ActiveModel::Dirty

      attribute :text, :string
      validates :text, no_admin_links: true

      class << self
        def name = 'Sample'
      end
    end
  end
  let(:record) { model.new(text:) }

  # The test environment's own host is example.com
  shared_examples 'an admin link' do |link|
    let(:text) { "See #{markdown.gsub('LINK', link)}" }

    it "rejects #{link}" do
      expect(record).not_to be_valid
      expect(record.errors[:text].first).to include(link)
    end
  end

  context 'with inline links' do
    let(:markdown) { '[here](LINK)' }

    it_behaves_like 'an admin link', '/admin/posts/R4X9J6'
    it_behaves_like 'an admin link', '/admin'
    it_behaves_like 'an admin link', '/admin?page=2'
    it_behaves_like 'an admin link', 'https://example.com/admin/posts/R4X9J6'
    it_behaves_like 'an admin link', 'https://EXAMPLE.com/admin/plots/1'
  end

  context 'with other kinds of link' do
    it_behaves_like 'an admin link', '/admin/media.png' do
      let(:markdown) { '![alt](LINK)' }
    end

    it_behaves_like 'an admin link', 'https://example.com/admin/users/1' do
      let(:markdown) { 'LINK' }
    end

    it_behaves_like 'an admin link', '/admin/posts/1' do
      let(:markdown) { "[here][ref]\n\n[ref]: LINK" }
    end

    it_behaves_like 'an admin link', '/admin/posts/1' do
      let(:markdown) { '<a href="LINK">here</a>' }
    end
  end

  context 'with links that are fine' do
    [
      '/posts/R4X9J6',
      '/administrators',
      'https://other.example.org/admin/posts/1',
      'https://example.com/posts/R4X9J6',
      'mailto:someone@example.com'
    ].each do |link|
      it "accepts #{link}" do
        expect(model.new(text: "[here](#{link})")).to be_valid
      end
    end

    it 'accepts a mention of /admin that is not a link' do
      expect(model.new(text: 'Go to `/admin/posts` yourself')).to be_valid
    end

    it 'accepts blank text' do
      expect(model.new(text: nil)).to be_valid
    end
  end

  describe 'error message' do
    let(:text) { '[a](/admin/posts/1) [b](/admin/posts/2) [c](/admin/posts/1)' }

    it 'lists each distinct link once and says how to fix it' do
      record.validate

      expect(record.errors[:text].size).to eq(2)
      expect(record.errors.full_messages.first).to include("can't open", 'public link', "remove '/admin'")
    end
  end

  describe 'only when the text has changed' do
    it 'does not check an unchanged value' do
      record = model.new
      record.text = '[a](/admin/posts/1)'
      record.changes_applied

      expect(record).to be_valid
    end

    it 'checks again once the text is edited' do
      record = model.new
      record.text = '[a](/admin/posts/1)'
      record.changes_applied
      record.text = '[a](/admin/posts/1) more words'

      expect(record).not_to be_valid
    end
  end
end
