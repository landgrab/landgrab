# frozen_string_literal: true

RSpec.describe StaticPagesController do
  describe 'GET static_pages#explore' do
    subject(:do_get) { get :explore }

    # The seeded project (from db:setup) must not count towards the projects this spec creates
    before { Project.find_each { |project| project.update!(public: false) } }

    it 'sends the user to the project when there is only one public project' do
      project = create(:project)

      do_get

      expect(response).to redirect_to(explore_project_path(project))
    end

    it 'ignores private projects' do
      project = create(:project)
      create(:project, public: false)

      do_get

      expect(response).to redirect_to(explore_project_path(project))
    end

    it 'lets the user choose when there are several public projects' do
      create_list(:project, 2)

      do_get

      expect(response).to redirect_to(projects_path)
    end

    it 'says so when there are no projects' do
      do_get

      expect(response).to redirect_to(root_url)
      expect(flash[:danger]).to include('No projects exist')
    end
  end
end
