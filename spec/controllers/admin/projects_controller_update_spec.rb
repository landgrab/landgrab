# frozen_string_literal: true

RSpec.describe Admin::ProjectsController do
  render_views

  let(:admin) { create(:user, admin: true) }
  let(:project) { create(:project, slug: 'fens') }

  before { sign_in(admin, scope: :user) }

  describe 'GET edit' do
    it 'offers to edit the email copy of an email that is being sent' do
      project.update!(tile_reminder_subject: 'Pick a tile', tile_reminder_body: 'Come and choose one')
      get :edit, params: { id: project.slug }

      expect(response.parsed_body.css('a[data-bs-toggle="modal"]').map(&:text))
        .to eq(['Edit email copy', 'Set email copy to enable sending', 'Set email copy to enable sending'])
    end
  end

  describe 'PATCH update' do
    it 'changes the slug' do
      patch :update, params: { id: project.slug, project: { slug: 'moors' } }

      expect(project.reload.slug).to eq('moors')
    end

    it 'finds the project by its old hashid too' do
      patch :update, params: { id: project.hashid, project: { title: 'Fenland' } }

      expect(project.reload.title).to eq('Fenland')
    end

    it 'rejects a slug used by another project' do
      create(:project, slug: 'moors')
      patch :update, params: { id: project.slug, project: { slug: 'moors' } }

      expect(project.reload.slug).to eq('fens')
    end

    it 'shows the current address on the edit form' do
      get :edit, params: { id: project.slug }

      expect(response.parsed_body.at_css('input[name="project[slug]"]')['value']).to eq('fens')
    end
  end
end
