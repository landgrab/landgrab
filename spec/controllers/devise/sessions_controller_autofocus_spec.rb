# frozen_string_literal: true

RSpec.describe Devise::SessionsController do
  render_views

  before { request.env['devise.mapping'] = Devise.mappings[:user] }

  it 'starts the cursor in the email field of the sign in form' do
    get :new

    expect(response.parsed_body.at_css('input#user_email')['autofocus']).to be_present
  end
end
