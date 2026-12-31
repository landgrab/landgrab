# frozen_string_literal: true

RSpec.describe Admin::DashboardController do
  render_views

  it 'links to an admin who has no name by the start of their email address' do
    admin = create(:user, admin: true, first_name: nil, last_name: nil, email: 'warden@example.com')
    sign_in(admin, scope: :user)

    get :dashboard

    expect(response.body).to have_link('warden', href: admin_user_path(admin))
  end
end
