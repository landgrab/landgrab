# frozen_string_literal: true

RSpec.describe 'Sign up and log in' do
  let!(:project) { create(:project, title: 'Hedgerow Revival', public: true) }

  it 'registers a new account, logs out and logs back in' do
    visit new_user_registration_path
    expect(page).to have_button('Register')
    capture 'registration form'

    fill_in 'First name', with: 'Freya'
    fill_in 'Last name', with: 'Stark'
    fill_in 'Email', with: 'freya@example.com'
    fill_in 'Password', with: 'a-long-password', match: :prefer_exact
    fill_in 'Confirm password', with: 'a-long-password'
    capture 'registration form filled in'
    click_on 'Register'

    expect(page).to have_content('Log Out')
    capture 'welcome'

    click_on 'Log Out'
    click_on 'Log In'
    expect(page).to have_button('Log in')
    capture 'log in form'

    fill_in 'Email', with: 'freya@example.com'
    fill_in 'Password', with: 'a-long-password'
    click_on 'Log in'

    expect(page).to have_content('Log Out')
    capture 'logged in'
  end
end
