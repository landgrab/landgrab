# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Length limits in forms' do
  include Devise::Test::IntegrationHelpers

  def field(id)
    response.parsed_body.at_css("##{id}")
  end

  before { sign_in create(:user, admin: true) }

  it 'limits the profile fields as the server does' do
    get edit_user_registration_path

    expect(field('user_first_name')['maxlength']).to eq '255'
    expect(field('user_last_name')['maxlength']).to eq '255'
    expect(field('user_website_title')['maxlength']).to eq '255'
    expect(field('user_username').to_h).to include('minlength' => '3', 'maxlength' => '30')
  end

  it 'only lets the browser accept usernames the server would' do
    get edit_user_registration_path

    # The browser matches the pattern against the whole value
    pattern = /\A(?:#{field('user_username')['pattern']})\z/

    accepted = ['bob_99', ' bob ', 'bob smith', 'bob-99', 'bob.99'].grep(pattern)
    expect(accepted).to eq ['bob_99', ' bob ']
  end

  it 'limits the same fields when an admin edits a user' do
    get edit_admin_user_path(create(:user))

    expect(field('user_first_name')['maxlength']).to eq '255'
    expect(field('user_username').to_h).to include('minlength' => '3', 'maxlength' => '30')
  end
end
