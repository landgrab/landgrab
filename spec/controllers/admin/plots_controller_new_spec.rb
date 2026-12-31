# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET new' do
    it_behaves_like 'a new form with Markdown editors', { 'plot_description' => 'full' }
  end

  describe 'POST create' do
    it 'keeps the polygon editable when the save fails' do
      post :create, params: { plot: { title: '', polygon: build(:plot).polygon.as_text, project_id: create(:project).id } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("'blue', true)")
    end
  end
end
