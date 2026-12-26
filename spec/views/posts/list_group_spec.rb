# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'posts/_list_group' do # rubocop:disable RSpec/DescribeClass
  let(:project) { create(:project) }
  let(:html) { Nokogiri::HTML5.fragment(rendered) }
  let(:locals) { { posts: project.relevant_posts } }

  before do
    allow(view).to receive_messages(current_user: nil, user_signed_in?: false)
  end

  def create_project_post(title, published_at)
    create(:post, title:, published_at:).tap { |post| create(:post_association, post:, postable: project) }
  end

  context 'without any posts' do
    it 'says there are no related updates' do
      render partial: 'posts/list_group', locals: locals

      expect(rendered).to include('There are no related updates to show.')
    end
  end

  context 'with more posts than the limit' do
    before do
      create_project_post('Oldest', 3.days.ago)
      create_project_post('Newest', 1.day.ago)
      create_project_post('Middle', 2.days.ago)
      render partial: 'posts/list_group', locals: locals.merge(limit: 2, view_all_link: '/all')
    end

    it 'lists the newest posts first, up to the limit' do
      expect(html.css('.list-group-item h5').map { |h5| h5.text.squish }).to eq(%w[Newest Middle])
    end

    it 'links to all of the posts' do
      expect(html.css('a[href="/all"]').text).to include('View all 3 updates')
    end
  end

  context 'with previews shown' do
    it 'keeps the rendered preview inside its wrapper, without nesting paragraphs' do
      create_project_post('Newest', 1.day.ago).update!(preview: 'A short preview')

      render partial: 'posts/list_group', locals: locals.merge(show_preview: true)

      expect(html.css('.list-group-item .mb-1 p').text.squish).to eq('A short preview')
    end
  end
end
