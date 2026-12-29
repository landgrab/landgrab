# frozen_string_literal: true

RSpec.describe Admin::TeamsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET index with none' do
    it_behaves_like 'an admin index with a single empty state', 'No teams found'
  end

  describe 'GET index as CSV' do
    it 'lists every team' do
      team = create(:team, title: 'Rewilders, Ltd')

      get(:index, format: :csv)

      expect(CSV.parse(response.body, headers: true).map { |row| [row['Team ID'], row['Title']] }).to eq([[team.hashid, 'Rewilders, Ltd']])
    end
  end

  describe 'GET index with a team' do
    it 'labels the actions column for screen readers' do
      create(:team)

      get(:index)

      expect(response.body).to include('<th><span class="visually-hidden">Actions</span></th>')
    end
  end
end
