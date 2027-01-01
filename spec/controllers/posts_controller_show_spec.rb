# frozen_string_literal: true

RSpec.describe PostsController do
  describe 'GET posts#show comments' do
    let(:user) { create(:user) }
    let(:post) { create(:post, published_at: 1.day.ago) }

    before do
      tile = create(:tile)
      create(:subscription, tile:, subscriber: user)
      create(:post_association, post:, postable: tile)
      sign_in(user)
    end

    it 'lists them oldest first, whatever order they were saved in' do
      create(:user).then { |author| post.comments.create!(author:, text: 'Newer remark', public: true, created_at: 1.hour.ago) }
      post.comments.create!(author: user, text: 'Older remark', public: true, created_at: 2.hours.ago)

      get :show, params: { id: post.hashid }

      expect(response.body).to match(/Older remark.*Newer remark/m)
    end
  end

  render_views

  describe 'GET posts#show' do
    subject(:do_get) do
      get :show, params: { id: post.hashid }
    end

    let(:user) { create(:user) }
    let(:subscription) { create(:subscription, subscriber: user) }
    let(:project) { create(:project) }
    let(:tile) { create(:tile) }
    let(:post) { create(:post, title: 'post title', body: 'post body', preview: 'post preview') }

    before do
      sign_in(user)
    end

    context 'when signed out' do
      before do
        sign_out(user)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows sign-in link' do
        do_get

        expect(response.body).to include(new_user_session_path)
      end

      it 'describes a Markdown preview in plain text when the page is shared' do
        post.update!(preview: '**Big news:** we planted a _hedge_.')

        do_get

        description = response.parsed_body.at_css('meta[property="og:description"]')['content']
        expect(description).to eq 'Big news: we planted a hedge.'
      end

      it 'shows the post preview anyway' do
        do_get

        expect(response.body).to include(post.preview)
      end

      it 'does not show the post body' do
        do_get

        expect(response.body).not_to include(post.body)
      end
    end

    context 'when there is no tile left to subscribe to' do
      before do
        taken = create(:tile)
        create(:subscription, tile: taken)
        create(:post_association, post:, postable: taken)
      end

      it "doesn't suggest subscribing to read the post" do
        do_get

        expect(response.body).not_to include('to a related tile')
      end
    end

    context 'when a related tile is available' do
      before { create(:post_association, post:, postable: tile) }

      it 'suggests subscribing to read the post' do
        do_get

        expect(response.body).to include('to a related tile')
      end
    end

    context 'with no associated places' do
      it 'shows that nothing is associated' do
        do_get

        expect(response.body).to include("post isn't associated with any places")
      end
    end

    context 'with an associated plot and its project' do
      let(:plot) { create(:plot, title: 'Meadow Edge', project: create(:project, title: 'Hedgerow Revival')) }

      before do
        create(:post_association, post:, postable: plot)
        create(:post_association, post:, postable: plot.project)
      end

      it 'lists both under associated places' do
        do_get

        expect(response.body).to include('Associated Places', 'Meadow Edge', 'Hedgerow Revival')
      end
    end

    context 'with an associated tile but no subscription' do
      before do
        create(:post_association, post:, postable: tile)
      end

      it 'shows the post preview' do
        do_get

        expect(response.body).to include(post.preview)
      end

      it 'does not record a post view' do
        expect { do_get }.not_to change(PostView, :count)
      end

      it 'mentions the tile' do
        do_get

        expect(response.body).to include(tile.w3w)
      end

      it 'does not show an empty associated places heading' do
        do_get

        expect(response.body).not_to include('Associated Places')
      end
    end

    context 'with an associated tile subscribed by current user' do
      before do
        create(:post_association, post:, postable: tile)
        create(:subscription, subscriber: user, tile:)
      end

      it 'returns a 200 status code' do
        do_get

        expect(response).to have_http_status(:ok)
      end

      it 'shows the full post body' do
        do_get

        expect(response.body).to include(post.body)
      end

      it 'renders accessible copy-link feedback without a blocking alert' do
        do_get

        expect(response.body).to include('data-clipboard-text')
        expect(response.body).to include('aria-live="polite"')
        expect(response.body).not_to include('alert(')
      end

      it 'creates a post view and renders a link to share access' do
        expect { do_get }.to change(PostView, :count).by(1)

        pv = PostView.last
        expect(response.body).to include(access_post_url(post, access_key: pv.shared_access_key))
      end

      it 'mentions the tile' do
        do_get

        expect(response.body).to include(tile.w3w)
      end

      it 'renders a Bootstrap collapse toggle for the share link explanation' do
        do_get

        expect(response.body).to include('data-bs-target="#shared-access-link-long"')
      end

      it 'does not use a javascript: href for the share link explanation' do
        do_get

        expect(response.body).not_to include('showSharedAccessLinkDetails')
      end
    end
  end

  describe 'GET posts#access' do
    let(:user) { create(:user) }
    let(:post_record) { create(:post, :viewed_by_subscriber) }
    let(:sharer) { post_record.viewers.first }

    before do
      post_record.post_views.create!(user: sharer, shared_access_key: 'sharedkey')
    end

    def do_get
      get :access, params: { id: post_record.hashid, access_key: 'sharedkey' }
    end

    it 'does not offer the comment form to a signed-in non-subscriber' do
      sign_in(user)
      do_get

      expect(response.body).to include(post_record.body)
      expect(response.body).not_to include('Add Comment')
    end

    it 'offers the comment form to a signed-in subscriber' do
      sign_in(sharer)
      do_get

      expect(response.body).to include('Add Comment')
    end
  end

  describe 'GET posts#show without access to the post' do
    render_views

    let(:tile) { create(:tile) }
    let(:post) { create(:post, published_at: 1.day.ago) }

    before do
      create(:post_association, post:, postable: tile)
      sign_in(create(:user))
    end

    it 'names and links to the tile it offers' do
      get :show, params: { id: post.hashid }

      expect(response.parsed_body.at_css("a[href='#{tile_path(tile)}'] code")&.text).to eq("///#{tile.w3w}")
    end
  end
end
