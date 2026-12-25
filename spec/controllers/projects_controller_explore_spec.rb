# frozen_string_literal: true

RSpec.describe ProjectsController do
  render_views

  describe 'GET projects#explore' do
    subject(:do_get) { get :explore, params: { id: project.slug } }

    let(:project) { create(:project) }
    let(:plot) { create(:plot, project:, title: 'Fen Plot') }
    let!(:tile) { create(:tile, plot:) }

    it 'works when logged out' do
      do_get

      expect(response).to have_http_status(:ok)
    end

    it 'names the project' do
      do_get

      expect(response.body).to include("Explore #{project.title}")
    end

    it 'shows a plot of the project' do
      do_get

      expect(response.body).to include('Fen Plot')
    end

    context 'when several tiles are available' do
      before { create(:tile, plot:) }

      it 'links to searching for a tile in the project' do
        do_get

        expect(response.body).to include(find_tile_project_path(project))
      end
    end

    context 'when other projects also have available tiles' do
      before do
        other_plot = create(:plot, title: 'Moor Plot',
                                   polygon: 'POLYGON ((-1.02018 52.51576, -1.02002 52.51591, -1.01981 52.51558, -1.02018 52.51576))')
        create(:tile, plot: other_plot)
      end

      it 'only ever picks a plot from this project' do
        10.times { get :explore, params: { id: project.slug } }

        expect(response.body).not_to include('Moor Plot')
      end
    end

    context 'when the project also has a plot without any tiles' do
      before do
        create(:plot, project:, title: 'Empty Plot',
                      polygon: 'POLYGON ((-1.02018 52.51576, -1.02002 52.51591, -1.01981 52.51558, -1.02018 52.51576))')
      end

      it 'never picks the empty plot' do
        10.times { get :explore, params: { id: project.slug } }

        expect(response.body).not_to include('Empty Plot')
      end
    end

    context 'when the project has no available tiles' do
      before { create(:subscription, tile:, project:) }

      it 'sends the user to the project page' do
        do_get

        expect(response).to redirect_to(project_path(project))
      end

      it 'explains why' do
        do_get

        expect(flash[:danger]).to include('no available tiles')
      end
    end

    context 'when addressed by hashid' do
      subject(:do_get) { get :explore, params: { id: project.hashid } }

      it 'redirects to the slug URL' do
        do_get

        expect(response).to redirect_to(explore_project_path(project.slug))
      end
    end
  end
end
