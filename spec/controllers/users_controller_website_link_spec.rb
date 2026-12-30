# frozen_string_literal: true

RSpec.describe UsersController do
  render_views

  it "marks a user's website link as user content which search engines shouldn't follow" do
    create(:user, username: 'ada', website_url: 'https://example.com/ada')

    get :profile, params: { username: 'ada' }

    expect(response.parsed_body.at_css('a[href="https://example.com/ada"]')['rel']).to eq('nofollow ugc noopener')
  end
end
