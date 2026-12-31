# frozen_string_literal: true

RSpec.describe Admin::PostsController do
  render_views

  let(:admin) { create(:user, admin: true) }
  let(:post_record) { create(:post) }
  let(:plot) { create(:plot) }
  let(:associated_tile) { create(:tile, plot: plot, w3w: 'apple.banana.cherry') }
  let(:unassociated_tile) { create(:tile, plot: plot, w3w: 'grape.orange.lemon') }
  let(:other_plot) do
    create(:plot, title: 'Other Plot', project: plot.project,
                  polygon: 'POLYGON ((-1.02018 52.51576, -1.02002 52.51591, -1.01981 52.51558, -1.02018 52.51576))')
  end
  let(:tile_in_other_plot) { create(:tile, plot: other_plot, w3w: 'kiwi.melon.pear') }

  before do
    sign_in(admin, scope: :user)
    create(:post_association, post: post_record, postable: associated_tile)
    create(:post_association, post: post_record, postable: tile_in_other_plot)
    unassociated_tile
  end

  describe 'GET bulk_association_edit' do
    subject(:do_get) { get :bulk_association_edit, params: { id: post_record.hashid, plot: plot.hashid } }

    it 'pre-selects every tile already associated, including those outside the plot' do
      do_get

      seeded = response.body[/(\[[^\[\]]*\])\.forEach\(\(w3w\) => w3wList\.add/, 1]
      expect(JSON.parse(seeded)).to contain_exactly('apple.banana.cherry', 'kiwi.melon.pear')
    end

    it 'links back to the post being associated' do
      do_get

      link = response.parsed_body.xpath("//a[normalize-space()='#{post_record.title}']").first
      expect(link['href']).to eq admin_post_path(post_record)
    end

    it 'does not let the list be typed into, as tile clicks would overwrite it' do
      do_get

      expect(response.body).to have_css('textarea#w3w_list[readonly]')
    end

    it 'links to choosing another plot' do
      do_get

      expect(response.body).to have_link('Choose another plot', href: bulk_association_edit_admin_post_path(post_record))
    end

    it 'marks the associated tiles as selected on the map' do
      do_get

      expect(response.body).to include('tile.properties.focussed = w3wList.has(tile.properties.w3w)')
    end
  end

  describe 'GET bulk_association_edit for a plot with no tiles' do
    it 'says so instead of drawing a blank map' do
      empty_plot = create(:plot, title: 'Empty Plot', polygon: 'POLYGON ((-2.02018 53.51576, -2.02002 53.51591, -2.01981 53.51558, -2.02018 53.51576))')

      get :bulk_association_edit, params: { id: post_record.hashid, plot: empty_plot.hashid }

      expect(response.body).to include('has no tiles to choose from yet')
      expect(response.body).not_to include('L.map(')
    end
  end

  describe 'POST bulk_association_update' do
    it 'makes the post associated with exactly the listed tiles' do
      post :bulk_association_update, params: { id: post_record.hashid, w3w_list: "#{unassociated_tile.w3w},\n#{tile_in_other_plot.w3w}" }

      expect(post_record.reload.associated_tiles).to contain_exactly(unassociated_tile, tile_in_other_plot)
    end

    it 'redirects to the post' do
      post :bulk_association_update, params: { id: post_record.hashid, w3w_list: associated_tile.w3w }

      expect(response).to redirect_to(admin_post_path(post_record))
    end

    it 'removes every tile when the list is blank' do
      post :bulk_association_update, params: { id: post_record.hashid, w3w_list: '' }

      expect(post_record.reload.associated_tiles).to be_empty
    end

    context 'with an unknown address' do
      let(:params) { { id: post_record.hashid, plot: 'abc', w3w_list: "#{unassociated_tile.w3w},\nno.such.place" } }

      it 'leaves the associations unchanged' do
        expect { post :bulk_association_update, params: params }.not_to(change { post_record.reload.associated_tiles.to_a })
      end

      it 'redirects back to the map with an error naming the address' do
        post :bulk_association_update, params: params

        expect(response).to redirect_to(bulk_association_edit_admin_post_path(post_record, plot: 'abc'))
        expect(flash[:danger]).to include('no.such.place')
      end
    end
  end
end
