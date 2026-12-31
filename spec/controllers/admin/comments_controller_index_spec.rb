# frozen_string_literal: true

RSpec.describe Admin::CommentsController do
  render_views

  let(:admin) { create(:user, admin: true) }
  let(:author) { create(:user) }
  let(:post_record) { create(:post) }

  let!(:match) { Comment.create!(author:, post: post_record, text: 'Lovely hedgerow') }
  let!(:other_post) { Comment.create!(author:, post: create(:post), text: 'Muddy field') }
  let!(:other_author) { Comment.create!(author: create(:user), post: post_record, text: 'Noisy rooks') }

  before { sign_in(admin, scope: :user) }

  describe 'GET index' do
    it 'lists every comment' do
      get :index

      expect(response.body).to include(match.text, other_post.text, other_author.text)
    end

    it 'says whether each comment is public or private' do
      Comment.update_all(public: false) # rubocop:disable Rails/SkipsModelValidations
      match.update!(public: true)

      get :index

      expect(response.parsed_body.css('tbody td:nth-child(5)').map(&:text)).to contain_exactly('Public', 'Private', 'Private')
    end

    it 'keeps line breaks and escapes markup in comment text' do
      Comment.create!(author:, post: post_record, text: "First line\n<b>Second</b> line")

      get :index

      expect(response.body).to include("First line\n<br />&lt;b&gt;Second&lt;/b&gt; line")
    end

    it 'filters by post and author together' do
      get :index, params: { post: post_record.hashid, author: author.hashid }

      expect(response.body).to include(match.text)
      expect(response.body).not_to include(other_post.text, other_author.text)
    end

    it 'responds with not found for an unknown author' do
      get :index, params: { author: 'UNKNOWN' }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'GET show' do
    it 'says when a comment is private' do
      match.update!(public: false)

      get :show, params: { id: match.hashid }

      expect(response.body).to include('Visibility', 'Private')
    end
  end

  describe 'GET index without any comments' do
    render_views

    it 'says so without drawing an empty table' do
      Comment.delete_all

      get :index

      expect(response.body).to include('No comments found')
      expect(response.body).to have_no_css('table')
    end
  end
end
