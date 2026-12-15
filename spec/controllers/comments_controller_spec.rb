# frozen_string_literal: true

RSpec.describe CommentsController do
  let(:user) { create(:user) }
  let(:post_record) { create(:post) }
  let!(:comment) { Comment.create!(author: user, post: post_record, text: 'Hello') }

  before { sign_in(user) }

  describe 'PATCH comments#update' do
    it 'updates the user\'s own comment' do
      patch :update, params: { id: comment.hashid, comment: { post_id: post_record.hashid, text: 'Edited' } }

      expect(response).to redirect_to(post_path(post_record))
      expect(comment.reload.text).to eq('Edited')
    end

    it 'responds with not found for a comment authored by someone else' do
      other = Comment.create!(author: create(:user), post: post_record, text: 'Theirs')

      patch :update, params: { id: other.hashid, comment: { post_id: post_record.hashid, text: 'Hijacked' } }

      expect(response).to have_http_status(:not_found)
      expect(other.reload.text).to eq('Theirs')
    end
  end

  describe 'DELETE comments#destroy' do
    it 'deletes the user\'s own comment' do
      expect { delete :destroy, params: { id: comment.hashid } }.to change(Comment, :count).by(-1)
    end

    it 'responds with not found for a comment that does not exist' do
      delete :destroy, params: { id: 'doesnotexist' }

      expect(response).to have_http_status(:not_found)
    end
  end
end
