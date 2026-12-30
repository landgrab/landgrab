# frozen_string_literal: true

RSpec.describe Admin::DashboardController do
  render_views

  before do
    sign_in(create(:user, admin: true))
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with('HEROKU_SLUG_COMMIT', nil).and_return('0123456789abcdef')
    allow(ENV).to receive(:fetch).with('HEROKU_SLUG_COMMIT').and_return('0123456789abcdef')
    allow(ENV).to receive(:fetch).with('HEROKU_RELEASE_CREATED_AT', nil).and_return(2.days.ago.iso8601)
    allow(ENV).to receive(:fetch).with('HEROKU_RELEASE_CREATED_AT').and_return(2.days.ago.iso8601)
  end

  it 'says how long ago the release was deployed' do
    get :settings

    expect(response.body).to include('deployed 2 days ago')
  end
end
