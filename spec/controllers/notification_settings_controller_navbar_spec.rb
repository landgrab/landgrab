# frozen_string_literal: true

RSpec.describe NotificationSettingsController do
  render_views

  it 'highlights Settings in the navbar on a settings tab other than Profile' do
    sign_in(create(:user))

    get :edit

    link = response.parsed_body.at_css('nav.navbar a.nav-link.active')
    expect(link.text.strip).to eq 'Settings'
  end
end
