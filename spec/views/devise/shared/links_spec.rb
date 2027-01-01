# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'devise/shared/_links' do # rubocop:disable RSpec/DescribeClass
  before do
    without_partial_double_verification do
      allow(view).to receive_messages(
        resource_name: :user,
        resource_class: User,
        devise_mapping: Devise.mappings[:user],
        controller_name: 'confirmations',
        enabled_login_providers: { 'google_oauth2' => 'Google' }
      )
    end
  end

  it 'renders social sign-in as a POST form, since there is no rails-ujs to turn a link into one' do
    render

    form = Nokogiri::HTML.fragment(rendered).at_css('form[action="/users/auth/google_oauth2"]')
    expect(form['method']).to eq('post')
    expect(form.at_css('button').text).to eq('Sign in with Google')
  end
end
