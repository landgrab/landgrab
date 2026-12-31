# frozen_string_literal: true

RSpec.describe Admin::UsersController do
  render_views

  let(:user) { create(:user) }

  before { sign_in create(:user, admin: true) }

  it "highlights the section on a record's own page" do
    request.path = "/admin/users/#{user.hashid}"

    get :show, params: { id: user.hashid }

    expect(response.body).to have_css('#adminNavbarSupportedContent a.dropdown-toggle.active', text: 'People', count: 1)
  end
end
