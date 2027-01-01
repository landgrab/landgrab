# frozen_string_literal: true

RSpec.describe 'layouts/_log_in_or_register' do # rubocop:disable RSpec/DescribeClass
  it 'links to signing in and registering, and says what for' do
    render 'layouts/log_in_or_register', purpose: 'to subscribe to this tile'

    page = Nokogiri::HTML5.fragment(rendered)
    expect(page.css('a').pluck('href')).to eq([new_user_session_path, new_user_registration_path])
    expect(page.text.squish).to eq('You need to sign in or register to subscribe to this tile.')
  end
end
