# frozen_string_literal: true

RSpec.describe Admin::PlotsController do
  render_views

  before { sign_in(create(:user, admin: true), scope: :user) }

  it 'says what changing the outline of an existing plot does to its tiles' do
    get :edit, params: { id: create(:plot).hashid }

    expect(response.body).to include('Tiles left outside the new outline are removed')
  end

  it 'says how to draw the outline of a new plot' do
    get :new

    expect(response.body).to include('Use the polygon icon on the map below')
  end
end
