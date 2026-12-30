# frozen_string_literal: true

RSpec.describe Admin::TeamsController do
  render_views

  before { sign_in(create(:user, admin: true)) }

  def cancel_link
    response.parsed_body.xpath("//a[normalize-space()='Cancel']").first
  end

  it 'offers a way back to the list from the new form' do
    get :new

    expect(cancel_link['href']).to eq(admin_teams_path)
  end

  it 'offers a way back to the record from the edit form' do
    team = create(:team)

    get :edit, params: { id: team.slug }

    expect(cancel_link['href']).to eq(admin_team_path(team))
  end
end
