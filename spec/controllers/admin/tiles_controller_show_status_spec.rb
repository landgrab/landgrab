# frozen_string_literal: true

RSpec.describe Admin::TilesController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  it "shows the status of the tile's subscription" do
    subscription = create(:subscription, tile: create(:tile), stripe_status: :canceled)

    get :show, params: { id: subscription.tile.hashid }

    expect(response.body).to have_css('p', text: /This tile is already.+Canceled/m)
  end
end
