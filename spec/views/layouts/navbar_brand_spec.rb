# frozen_string_literal: true

RSpec.describe 'layouts/_navbar' do # rubocop:disable RSpec/DescribeClass
  before do
    # These come from the controller, which a view spec doesn't have
    without_partial_double_verification do
      allow(view).to receive_messages(current_project: nil, current_user: nil, user_signed_in?: false)
    end
    stub_const('ENV', ENV.to_h.merge('SITE_LOGO_URL' => 'https://example.com/logo.png'))
  end

  it 'links home once, with the logo and the site name together' do
    render 'layouts/navbar'

    home_links = Nokogiri::HTML5.fragment(rendered).css('a.navbar-brand[href="/"]')
    expect(home_links.size).to eq(1)
    expect(home_links.first.text.squish).to eq(LandgrabService.site_title)
    expect(home_links.first.at_css('img')['alt']).to eq('')
  end
end
