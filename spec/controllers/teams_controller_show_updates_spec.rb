# frozen_string_literal: true

RSpec.describe TeamsController do
  render_views

  let(:team) { create(:team) }

  it 'puts the team updates heading and list in a column, so they line up with the rest of the page' do
    sign_in(create(:user, team:))

    get :show, params: { id: team.slug }

    expect(response.parsed_body.css('.row > .col-12 > h2').map { |h2| h2.text.strip }).to include('Team Updates')
  end
end
