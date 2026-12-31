# frozen_string_literal: true

RSpec.describe NotificationSettingsController do
  render_views

  it 'heads the page with a level one heading' do
    sign_in(create(:user))

    get :edit

    expect(response.parsed_body.css('h1').map { |heading| heading.text.strip }).to eq ['Notifications']
  end
end
