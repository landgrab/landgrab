# frozen_string_literal: true

RSpec.describe Admin::TeamsController do
  render_views

  let(:team) { create(:team, website: 'https://team.example.com') }

  before do
    team
    sign_in(create(:user, admin: true))
  end

  it 'links to the website from the list' do
    get :index

    expect(response.parsed_body.at_css("a[href='https://team.example.com']")).to be_present
  end

  it 'links to the website from the team page' do
    get :show, params: { id: team.slug }

    expect(response.parsed_body.at_css("a[href='https://team.example.com']")).to be_present
  end
end
