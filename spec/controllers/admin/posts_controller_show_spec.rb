# frozen_string_literal: true

RSpec.describe Admin::PostsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET show bulletins' do
    it 'links to the bulletins which included the post' do
      bulletin = create(:bulletin, subject: 'Spring news')

      get :show, params: { id: bulletin.posts.first.to_param }

      expect(response.body).to have_link('Spring news', href: admin_bulletin_path(bulletin))
    end

    it 'says when the post has not been in a bulletin' do
      get :show, params: { id: create(:post).to_param }

      expect(response.body).to include('Not included in any bulletin')
    end
  end
end
