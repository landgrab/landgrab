# frozen_string_literal: true

RSpec.describe StaticPagesController do
  render_views

  describe 'GET static_pages#homepage' do
    # The seeded project (from db:setup) must not count towards the projects each example creates
    before { Project.find_each { |project| project.update!(public: false) } }

    context 'with a single public project' do
      it 'goes straight into that project' do
        project = create(:project)

        get :homepage

        expect(response).to redirect_to(project_path(project))
      end
    end

    context 'with several public projects' do
      it 'lets the user choose a project' do
        create_list(:project, 2)

        get :homepage

        expect(response).to redirect_to(projects_path)
      end
    end

    context 'when signed out' do
      it 'renders a sign-in link' do
        get :homepage

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Sign In')
      end
    end

    context 'when signed in' do
      let(:user) { create(:user) }

      before do
        sign_in(user)
      end

      it 'renders a sign-out link' do
        get :homepage

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('Sign Out')
      end
    end
  end
end
