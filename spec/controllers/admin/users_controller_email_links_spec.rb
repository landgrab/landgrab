# frozen_string_literal: true

RSpec.describe Admin::UsersController do
  render_views

  before { sign_in(create(:user, admin: true)) }

  it 'makes each email address on the list a link to write to it' do
    user = create(:user)

    get :index

    expect(response.parsed_body.at_css("a[href='mailto:#{user.email}']")).to be_present
  end

  it 'links the email address on a user page' do
    user = create(:user)

    get :show, params: { id: user.hashid }

    expect(response.parsed_body.at_css("a[href='mailto:#{user.email}']")).to be_present
  end
end
