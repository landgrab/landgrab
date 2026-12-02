# frozen_string_literal: true

RSpec.describe Admin::TeamsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET new' do
    it_behaves_like 'a new form with Markdown editors', { 'team_description' => 'full' }
  end
end
