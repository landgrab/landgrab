# frozen_string_literal: true

RSpec.describe CommentsController do
  let(:user) { create(:user) }
  let(:post_record) { create(:post) }
  let(:tile) { create(:tile) }
  let!(:comment) { Comment.create!(author: user, post: post_record, text: 'Hello') }

  before do
    create(:subscription, tile:, subscriber: user)
    create(:post_association, post: post_record, postable: tile)
    sign_in(user)
  end

  describe 'POST comments#create' do
    it 'creates a comment' do
      expect do
        post :create, params: { comment: { post_id: post_record.hashid, text: 'Nice', public: true } }
      end.to change(Comment, :count).by(1)

      expect(response).to redirect_to(post_path(post_record))
      expect(flash[:notice]).to eq('Comment was successfully created.')
    end

    it 'redirects with an error instead of failing when the text is blank' do
      expect do
        post :create, params: { comment: { post_id: post_record.hashid, text: '   ', public: true } }
      end.not_to change(Comment, :count)

      expect(response).to redirect_to(post_path(post_record))
      expect(flash[:danger]).to include("Text can't be blank")
    end
  end

  describe 'POST comments#create on a post the user cannot view' do
    let(:other_post) { create(:post, :viewed_by_subscriber) }

    def do_post(target)
      post :create, params: { comment: { post_id: target.hashid, text: 'Sneaky', public: true } }
    end

    it 'does not create a comment' do
      expect { do_post(other_post) }.not_to change(Comment, :count)

      expect(response).to redirect_to(post_path(other_post))
      expect(flash[:danger]).to eq('Only subscribers and team members connected to this post can comment.')
    end

    it 'does not create a comment on a post with no viewers' do
      unassociated_post = create(:post)

      expect { do_post(unassociated_post) }.not_to change(Comment, :count)
    end

    it 'does not create a comment for a user who only has a shared access link' do
      other_post.post_views.create!(user: other_post.viewers.first, shared_access_key: 'sharedkey')

      expect do
        post :create, params: { access_key: 'sharedkey',
                                comment: { post_id: other_post.hashid, text: 'Via link', public: true } }
      end.not_to change(Comment, :count)
    end
  end

  describe 'POST comments#create for an unknown post' do
    it 'responds with not found instead of failing' do
      expect do
        post :create, params: { comment: { post_id: 'doesnotexist', text: 'Nice', public: true } }
      end.not_to change(Comment, :count)

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'PATCH comments#update' do
    it 'updates the user\'s own comment' do
      patch :update, params: { id: comment.hashid, comment: { post_id: post_record.hashid, text: 'Edited' } }

      expect(response).to redirect_to(post_path(post_record))
      expect(comment.reload.text).to eq('Edited')
    end

    it 'does not move the comment to another post' do
      other_post = create(:post)

      patch :update, params: { id: comment.hashid, comment: { post_id: other_post.hashid, text: 'Moved' } }

      expect(comment.reload.post).to eq(post_record)
      expect(response).to redirect_to(post_path(post_record))
    end

    it 'redirects with an error instead of failing when the text is blank' do
      patch :update, params: { id: comment.hashid, comment: { post_id: post_record.hashid, text: '  ' } }

      expect(response).to redirect_to(post_path(post_record))
      expect(flash[:danger]).to include("Text can't be blank")
      expect(comment.reload.text).to eq('Hello')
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
