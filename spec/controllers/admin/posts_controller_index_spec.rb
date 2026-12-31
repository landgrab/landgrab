# frozen_string_literal: true

RSpec.describe Admin::PostsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET index with none' do
    it_behaves_like 'an admin index with a single empty state', 'No posts found'
  end

  describe 'GET index excerpts' do
    def cell_texts
      response.parsed_body.css('tbody td').map { |cell| cell.text.strip }
    end

    it 'shows the words of a Markdown preview without its syntax' do
      create(:post, preview: 'We planted **200 saplings** & [more](https://example.com).')

      get :index

      expect(cell_texts).to include('We planted 200 saplings & more.')
    end

    it 'shows a dash when there is no preview' do
      create(:post, preview: nil)

      get :index

      expect(cell_texts[1]).to eq '-'
    end
  end

  describe 'GET index filters' do
    it 'labels the author filter for screen readers' do
      get :index

      expect(response.parsed_body.at_css('label[for=author]').text).to eq 'Author'
    end
  end

  describe 'GET index filtered by plot or project' do
    let(:plot) { create(:plot) }
    let(:project) { create(:project) }

    before do
      create(:post, title: 'About the plot').tap { |post| create(:post_association, post:, postable: plot) }
      create(:post, title: 'About the project').tap { |post| create(:post_association, post:, postable: project) }
    end

    def listed_titles
      response.parsed_body.css('tbody td a').map(&:text)
    end

    it 'lists only posts attached to the plot, ignoring its project' do
      plot.update!(project:)

      get :index, params: { plot: plot.hashid }

      expect(listed_titles).to eq ['About the plot']
    end

    it 'lists only posts attached to the project' do
      get :index, params: { project: project.hashid }

      expect(listed_titles).to eq ['About the project']
    end
  end
end
