# frozen_string_literal: true

RSpec.describe Admin::PostViewsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  describe 'GET index as CSV' do
    it 'names the post and the user for each view' do
      user = create(:user, first_name: 'Sam', last_name: 'Walker')
      create(:post, title: 'Hedgerow update').post_views.create!(user:)

      get :index, format: :csv

      row = CSV.parse(response.body, headers: true).first
      expect(row.to_h).to include('User Name' => 'Sam Walker', 'Post Title' => 'Hedgerow update')
    end
  end
end
